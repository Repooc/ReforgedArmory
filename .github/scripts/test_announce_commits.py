"""Offline payload, batching, and webhook failure checks. Never contacts Discord."""

from contextlib import redirect_stdout
import importlib.util
import io
import json
import os
import re
import shlex
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
from urllib.error import HTTPError, URLError


spec = importlib.util.spec_from_file_location("commits", Path(__file__).with_name("announce_commits.py"))
commits = importlib.util.module_from_spec(spec)
spec.loader.exec_module(commits)
WEBHOOK = "https://discord.com/api/webhooks/123/test-secret"


def event(count=1, message="fix: improve layout"):
    return {
        "ref": "refs/heads/feature/layout", "before": "a" * 40, "after": "b" * 40,
        "repository": {"full_name": "Repooc/TestAddon"}, "sender": {"login": "Repooc"},
        "commits": [{"id": f"{number + 1:040x}", "message": message,
                     "author": {"name": "Test author"}} for number in range(count)],
    }


def text_parts(payload):
    if "embeds" in payload:
        embed = payload["embeds"][0]
        return [embed["title"], embed["description"], embed["footer"]["text"]]
    return [part["content"] for part in payload["components"][0]["components"] if part["type"] == 10]


class CommitAnnouncementTests(unittest.TestCase):
    def test_workflow_uses_plain_addon_name_and_own_sender(self):
        workflow = Path(__file__).parents[1] / "workflows/commits.yml"
        source = workflow.read_text(encoding="utf-8")
        commands = [line.strip().removeprefix("run: ") for line in source.splitlines()
                    if "run: python3 .github/scripts/announce_commits.py" in line]
        self.assertEqual(len(commands), 1)
        args = shlex.split(commands[0])
        self.assertEqual(args[:3], ["python3", ".github/scripts/announce_commits.py", "--addon-name"])
        self.assertEqual(len(args), 4)
        self.assertRegex(args[3], r"^[A-Za-z0-9][A-Za-z0-9 _-]*$")
        self.assertNotIn("Sniddl/discord-commits", source)
        self.assertIn("python3 .github/scripts/test_announce_commits.py", source)
        self.assertIn("vars.DISCORD_COMMITS_FORMAT || 'v2'", source)
        self.assertLess(source.index("Check commit notification sender"), source.index("Package development build"))
        self.assertLess(source.index("Package development build"), source.index("Notify development commits"))

    def test_single_commit_v2_layout(self):
        payload = commits.build_payloads(event(), "Test Addon")[0]
        self.assertEqual(payload["flags"], 32768)
        self.assertEqual(payload["allowed_mentions"], {"parse": []})
        self.assertNotIn("embeds", payload)
        self.assertNotIn("content", payload)
        container = payload["components"][0]
        self.assertEqual(container["type"], 17)
        self.assertEqual(container["accent_color"], 0x00FF98)
        self.assertIn("**1 commit**", text_parts(payload)[0])
        self.assertIn("Test author", "\n".join(text_parts(payload)))
        self.assertTrue(any(part["type"] == 12 for part in container["components"]))

    def test_footer_wording_and_part_numbers(self):
        for format in ("v2", "embed"):
            single = "\n".join(text_parts(commits.build_payloads(event(), "Test", format)[0]))
            self.assertIn("[Compare Push]", single)
            self.assertIn("Repooc Reforged", single)
            self.assertNotIn("Development build packaged", single)
            self.assertNotIn("Part 1/1", single)
            parts = commits.build_payloads(event(6), "Test", format)
            self.assertIn("Part 1/2", "\n".join(text_parts(parts[0])))
            self.assertIn("Part 2/2", "\n".join(text_parts(parts[1])))

    def test_large_push_keeps_every_commit_in_bounded_parts(self):
        for count in (1, 10, 16, 51):
            source = event(count)
            for format in ("v2", "embed"):
                payloads = commits.build_payloads(source, "Test Addon", format)
                self.assertEqual(len(payloads), (count + 4) // 5)
                output = "\n".join("\n".join(text_parts(payload)) for payload in payloads)
                for commit in source["commits"]:
                    self.assertEqual(output.count("/commit/" + commit["id"]), 1)
                for payload in payloads:
                    self.assertLessEqual(sum(map(commits.units, text_parts(payload))), 4000)
                    if format == "v2":
                        self.assertLessEqual(len(payload["components"][0]["components"]) + 1, 40)
                    else:
                        self.assertEqual(len(payload["embeds"]), 1)
                        self.assertLessEqual(commits.units(payload["embeds"][0]["description"]), 4096)

    def test_long_unicode_commits_split_by_text_budget(self):
        source = event(18, "🐉" * 500 + "\n\n" + "🐉" * 2000)
        payloads = commits.build_payloads(source, "🐉" * 100)
        self.assertGreater(len(payloads), 4)
        for payload in payloads:
            self.assertLessEqual(sum(map(commits.units, text_parts(payload))), 4000)
        self.assertIn("…", "".join(text_parts(payloads[0])))

    def test_commit_markdown_and_mentions_are_neutralized(self):
        payload = commits.build_payloads(event(message="fix: @everyone **bold** [link](https://example.com)\n\n<@123>"), "Test")[0]
        content = "\n".join(text_parts(payload))
        self.assertNotIn("@everyone", content)
        self.assertNotIn("<@123>", content)
        self.assertIn("\\*\\*bold", content)
        self.assertEqual(payload["allowed_mentions"], {"parse": []})

    def test_formats_keep_same_commit_boundaries(self):
        source = event(16)
        v2 = commits.build_payloads(source, "Test")
        embed = commits.build_payloads(source, "Test", "embed")
        for a, b in zip(v2, embed):
            for commit in source["commits"]:
                self.assertEqual(commit["id"] in json.dumps(a), commit["id"] in json.dumps(b))

    def test_only_last_part_includes_banner(self):
        for format in ("v2", "embed"):
            payloads = commits.build_payloads(event(16), "Test", format)
            self.assertTrue(all(commits.BANNER not in json.dumps(p) for p in payloads[:-1]))
            self.assertIn(commits.BANNER, json.dumps(payloads[-1]))

    def test_branch_urls_are_encoded_and_initial_push_uses_history(self):
        source = event()
        source["before"] = "0" * 40
        payload = json.dumps(commits.build_payloads(source, "Test"))
        self.assertIn("feature%2Flayout", payload)
        self.assertNotIn("/compare/", payload)

    def test_tags_deleted_branches_and_empty_pushes_do_not_send(self):
        for extra in ({"ref": "refs/tags/v1.0"}, {"deleted": True}, {"commits": []}):
            source = event(); source.update(extra)
            self.assertEqual(commits.build_payloads(source, "Test"), [])

    def test_invalid_metadata_rejected(self):
        source = event(); source["commits"][0]["id"] = "bad-sha"
        with self.assertRaises(ValueError): commits.build_payloads(source, "Test")
        with self.assertRaises(ValueError): commits.build_payloads(event(), "Test", "invalid")
        with self.assertRaises(ValueError): commits.build_payloads(event(), "Test", run_url="https://example.com/run")

    def test_webhook_url_enables_confirmation_and_components(self):
        url = commits.webhook_url(WEBHOOK + "?thread_id=456&wait=false", True)
        self.assertIn("thread_id=456", url)
        self.assertIn("wait=true", url)
        self.assertIn("with_components=true", url)
        self.assertNotIn("with_components", commits.webhook_url(WEBHOOK, False))
        for value in (WEBHOOK + "/github", "http://discord.com/api/webhooks/123/token", "https://example.com/api/webhooks/123/token"):
            with self.assertRaises(ValueError): commits.webhook_url(value, True)

    def test_delivery_checks_response_and_returns_message_id(self):
        response = io.BytesIO(b'{"id":"456"}')
        with patch.object(commits, "urlopen", return_value=response) as network:
            self.assertEqual(commits.post_webhook(WEBHOOK, commits.build_payloads(event(), "Test")[0]), "456")
        request = network.call_args.args[0]
        self.assertEqual(request.get_method(), "POST")
        self.assertIn("wait=true", request.full_url)
        self.assertIn("with_components=true", request.full_url)

    def test_http_rejection_is_failure_and_never_exposes_secret(self):
        for status in (400, 401, 403, 404, 500):
            failure = HTTPError(WEBHOOK, status, "test-secret", {}, io.BytesIO(b'private response'))
            with patch.object(commits, "urlopen", side_effect=failure) as network:
                with self.assertRaises(RuntimeError) as caught:
                    commits.post_webhook(WEBHOOK, {})
            self.assertIn(str(status), str(caught.exception))
            self.assertNotIn("test-secret", str(caught.exception))
            self.assertEqual(network.call_count, 1)

    def test_rate_limit_retries_only_rejected_send(self):
        failure = HTTPError(WEBHOOK, 429, "Rate limit", {}, io.BytesIO(b'{"retry_after":1.25}'))
        waits = []
        with patch.object(commits, "urlopen", side_effect=[failure, io.BytesIO(b'{"id":"789"}')]) as network:
            self.assertEqual(commits.post_webhook(WEBHOOK, {}, sleep=waits.append), "789")
        self.assertEqual(waits, [1.25])
        self.assertEqual(network.call_count, 2)

    def test_rate_limit_is_bounded_and_invalid_delays_fail(self):
        for body in (b'{"retry_after":999}', b'{"retry_after":-1}', b'{"retry_after":"nan"}', b'{}', b'invalid'):
            failure = HTTPError(WEBHOOK, 429, "Rate limit", {}, io.BytesIO(body))
            waits = []
            with patch.object(commits, "urlopen", side_effect=failure):
                with self.assertRaises(RuntimeError): commits.post_webhook(WEBHOOK, {}, sleep=waits.append)
            self.assertEqual(waits, [])
        errors = [HTTPError(WEBHOOK, 429, "Rate limit", {}, io.BytesIO(b'{"retry_after":0}')) for _ in range(4)]
        with patch.object(commits, "urlopen", side_effect=errors) as network:
            with self.assertRaises(RuntimeError): commits.post_webhook(WEBHOOK, {}, sleep=lambda _: None)
        self.assertEqual(network.call_count, 4)

    def test_uncertain_delivery_is_not_automatically_retried(self):
        for response in (io.BytesIO(b'invalid'), io.BytesIO(b'{}'), io.BytesIO(b'{"id":"invalid"}')):
            with patch.object(commits, "urlopen", return_value=response) as network:
                with self.assertRaises(RuntimeError): commits.post_webhook(WEBHOOK, {})
                self.assertEqual(network.call_count, 1)
        with patch.object(commits, "urlopen", side_effect=URLError(WEBHOOK)) as network:
            with self.assertRaises(RuntimeError) as caught: commits.post_webhook(WEBHOOK, {})
            self.assertNotIn("test-secret", str(caught.exception))
            self.assertEqual(network.call_count, 1)

    def test_partial_failure_reports_resume_part_and_keeps_summary(self):
        calls = []
        def post(webhook, payload):
            calls.append(payload)
            if len(calls) == 2: raise RuntimeError("HTTP 400")
            return "456"
        with tempfile.TemporaryDirectory() as directory:
            summary = Path(directory) / "summary.md"
            with patch.dict(os.environ, {"GITHUB_STEP_SUMMARY": str(summary)}), redirect_stdout(io.StringIO()):
                with self.assertRaises(RuntimeError) as caught:
                    commits.send_payloads([{}, {}, {}], WEBHOOK, post=post)
            self.assertIn("--start-part 2", str(caught.exception))
            self.assertEqual(len(calls), 2)
            self.assertIn("part 1/3 sent", summary.read_text(encoding="utf-8"))
        calls.clear()
        with redirect_stdout(io.StringIO()):
            commits.send_payloads([{"part":1}, {"part":2}, {"part":3}], WEBHOOK, start_part=3,
                                  post=lambda webhook, payload: calls.append(payload) or "789")
        self.assertEqual(calls, [{"part":3}])

    def test_start_part_validation(self):
        for number in (0, -1, 3):
            with self.assertRaises(ValueError): commits.send_payloads([{}], WEBHOOK, number)

    def test_dry_run_uses_event_file_and_never_sends(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "event.json"
            path.write_text(json.dumps(event(16)), encoding="utf-8")
            for format in ("v2", "embed"):
                output = io.StringIO()
                env = {"GITHUB_EVENT_PATH": str(path), "DISCORD_COMMITS_FORMAT": format, "DISCORD_COMMITS_WEBHOOK": "", "GITHUB_REPOSITORY": "Repooc/TestAddon", "GITHUB_RUN_ID": "123"}
                with patch.dict(os.environ, env), patch.object(sys, "argv", ["announce", "--addon-name", "Test", "--dry-run"]), patch.object(commits, "send_payloads") as network, redirect_stdout(output):
                    commits.main()
                network.assert_not_called()
                payloads = json.loads(output.getvalue())
                self.assertEqual(len(payloads), 4)
                self.assertEqual("components" in payloads[0], format == "v2")

    def test_empty_push_requires_no_secret(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "event.json"
            path.write_text(json.dumps(event(0)), encoding="utf-8")
            with patch.dict(os.environ, {"GITHUB_EVENT_PATH": str(path), "DISCORD_COMMITS_WEBHOOK": ""}), patch.object(sys, "argv", ["announce"]), redirect_stdout(io.StringIO()):
                commits.main()


if __name__ == "__main__":
    unittest.main()
