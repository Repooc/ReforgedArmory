import importlib.util
from contextlib import redirect_stdout
import io
import json
import os
from pathlib import Path
import unittest
import sys
import tempfile
from unittest.mock import patch
from urllib.error import HTTPError


spec = importlib.util.spec_from_file_location("announce", Path(__file__).with_name("announce_release.py"))
announce = importlib.util.module_from_spec(spec)
spec.loader.exec_module(announce)
RELEASE = "https://github.com/Repooc/ReforgedArmory/releases/tag/0.1.0"


class AnnouncementTests(unittest.TestCase):
    def test_v2_layout_shares_release_data_with_embed(self):
        notes = "## 0.1.0\n\n### Added\n- separate tooltip offsets\n"
        embed = announce.build_payload("0.1.0", notes, RELEASE)["embeds"][0]
        payload = announce.build_payload("0.1.0", notes, RELEASE, message_format="v2")
        self.assertEqual(payload["flags"], 32768)
        self.assertNotIn("content", payload)
        self.assertNotIn("embeds", payload)
        self.assertEqual(payload["allowed_mentions"], {"parse": []})
        container = payload["components"][0]
        self.assertEqual(container["type"], 17)
        self.assertEqual(container["accent_color"], embed["color"])
        components = container["components"]
        text = "\n".join(item.get("content", "") for item in components)
        self.assertIn(embed["title"], text)
        self.assertIn("**Added**\n- separate tooltip offsets", text)
        self.assertIn(embed["fields"][1]["value"], text)
        self.assertIn(embed["footer"]["text"], text)
        buttons = next(item["components"] for item in components if item["type"] == 1)
        self.assertEqual([button["label"] for button in buttons], ["CurseForge", "Wago", "Release Notes"])
        self.assertTrue(all(button["style"] == 5 and "custom_id" not in button for button in buttons))
        self.assertEqual(buttons[-1]["url"], RELEASE)
        self.assertEqual(next(item for item in components if item["type"] == 12)["items"][0]["media"]["url"], embed["image"]["url"])

    def test_v2_long_notes_fit_text_and_component_limits(self):
        notes = "## 0.1.0\n\n### Fixed\n" + "\n".join(["- @everyone " + "😀" * 80] * 100)
        payload = announce.build_payload("0.1.0", notes, RELEASE, message_format="v2")

        def walk(items):
            for item in items:
                yield item
                yield from walk(item.get("components", []))

        items = list(walk(payload["components"]))
        self.assertLessEqual(len(items), 40)
        text = "\n".join(item.get("content", "") for item in items)
        self.assertLessEqual(announce.units(text), 4000)
        self.assertNotIn("@everyone", text)
        self.assertIn("More changes", text)
        embed = announce.build_payload("0.1.0", notes, RELEASE)["embeds"][0]
        v2_notes = payload["components"][0]["components"][2]["content"]
        self.assertTrue(embed["description"].startswith(v2_notes))

    @patch.dict(os.environ, {"GITHUB_OUTPUT": ""})
    def test_both_formats_use_same_send_and_publish_flow(self):
        for message_format in ("embed", "v2"):
            calls = []
            payload = announce.build_payload("0.1.0", "Maintenance release.", RELEASE, message_format=message_format)

            def post(path, token, body):
                calls.append((path, body))
                return {"id": "456"}

            announce.send_and_publish("123", "test-token", payload, post)
            self.assertEqual(calls[0], ("/channels/123/messages", payload))
            self.assertEqual(calls[1], ("/channels/123/messages/456/crosspost", {}))

    def test_format_setting_and_dry_run_never_send(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "CHANGELOG.md"
            path.write_text("## 0.1.0\n\n### Added\n- tooltip offsets", encoding="utf-8")
            env = {"GITHUB_REF_NAME": "0.1.0", "GITHUB_REPOSITORY": "Repooc/ReforgedArmory", "DISCORD_RELEASE_FORMAT": "v2", "ANNOUNCER_BOT_TOKEN": ""}
            for override, expected in (([], "v2"), (["--format", "embed"], "embed")):
                output = io.StringIO()
                with patch.dict(os.environ, env), patch.object(sys, "argv", ["announce", "--dry-run", "--changelog", str(path), *override]), patch.object(announce, "urlopen") as network, redirect_stdout(output):
                    announce.main()
                    network.assert_not_called()
                payload = json.loads(output.getvalue())
                self.assertEqual("components" in payload, expected == "v2")

    def test_unknown_format_is_rejected(self):
        with self.assertRaisesRegex(ValueError, "embed or v2"):
            announce.build_payload("0.1.0", "Notes", RELEASE, message_format="typo")

    def test_embed_layout(self):
        payload = announce.build_payload("0.1.0", "## 0.1.0\n\n### Added\n- separate tooltip offsets\n", RELEASE, "2026-12-09T00:00:00+00:00")
        embed = payload["embeds"][0]
        self.assertNotIn("content", payload)
        self.assertEqual(payload["allowed_mentions"], {"parse": []})
        self.assertEqual(embed["title"], "ReforgedArmory — 0.1.0")
        self.assertEqual(embed["url"], RELEASE)
        self.assertEqual(embed["color"], 0x00FF98)
        self.assertIn("**Added**\n- separate tooltip offsets", embed["description"])
        self.assertNotIn("## 0.1.0", embed["description"])
        self.assertEqual([field["name"] for field in embed["fields"]], ["Addon Pages", "Community"])
        self.assertEqual(embed["image"]["url"], announce.BANNER)
        self.assertIn("0.1.0", embed["footer"]["text"])
        json.dumps(payload)

    def test_long_notes_respect_embed_limits(self):
        notes = "## 0.1.0\n\n### Fixed\n" + "\n".join(["- @everyone " + "😀" * 80] * 100)
        embed = announce.build_payload("0.1.0", notes, RELEASE)["embeds"][0]
        self.assertLessEqual(announce.units(embed["description"]), 4096)
        total = sum(announce.units(embed[key]) for key in ("title", "description"))
        total += announce.units(embed["footer"]["text"])
        total += sum(announce.units(field["name"]) + announce.units(field["value"]) for field in embed["fields"])
        self.assertLessEqual(total, 6000)
        self.assertNotIn("@everyone", embed["description"])
        self.assertIn("More changes", embed["description"])
        self.assertIn(RELEASE, embed["description"])

    @patch.dict(os.environ, {"GITHUB_OUTPUT": ""})
    def test_send_then_publish(self):
        calls = []

        def post(path, token, payload):
            calls.append((path, payload))
            return {"id": "456"}

        payload = {"embeds": []}
        self.assertEqual(announce.send_and_publish("123", "test-token", payload, post), "456")
        self.assertEqual(calls, [("/channels/123/messages", payload), ("/channels/123/messages/456/crosspost", {})])

    def test_publish_existing_message_does_not_send_again(self):
        calls = []
        announce.send_and_publish("123", "test-token", None, lambda path, *_: calls.append(path), message_id="456")
        self.assertEqual(calls, ["/channels/123/messages/456/crosspost"])

    @patch.dict(os.environ, {"GITHUB_OUTPUT": ""})
    def test_publish_failure_reports_existing_message_without_resending(self):
        calls = []

        def post(path, *_):
            calls.append(path)
            if path.endswith("/crosspost"):
                raise RuntimeError("Discord request failed with HTTP 403.")
            return {"id": "456"}

        with self.assertRaisesRegex(RuntimeError, "456.*--message-id"):
            announce.send_and_publish("123", "test-token", {}, post)
        self.assertEqual(len(calls), 2)

    def test_send_failure_never_attempts_publish(self):
        calls = []

        def post(path, *_):
            calls.append(path)
            raise RuntimeError("Discord request failed with HTTP 403.")

        with self.assertRaises(RuntimeError):
            announce.send_and_publish("123", "test-token", {}, post)
        self.assertEqual(calls, ["/channels/123/messages"])

    def test_http_errors_do_not_expose_credentials(self):
        with patch.object(announce, "urlopen", side_effect=HTTPError(RELEASE, 403, "secret-value", {}, None)):
            with self.assertRaisesRegex(RuntimeError, "HTTP 403") as caught:
                announce.discord_post("/channels/123/messages", "secret-value", {})
        self.assertNotIn("secret-value", str(caught.exception))


if __name__ == "__main__":
    unittest.main()
