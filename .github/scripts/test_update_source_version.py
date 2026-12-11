"""Test release fallback updates against isolated Git histories."""

from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).with_name("update_source_version.py").resolve()


class SourceVersionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.repo = Path(self.temp.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Version Test")
        self.git("config", "user.email", "test@example.invalid")
        self.toc = self.repo / "ReforgedArmory/ReforgedArmory.toc"
        self.toc.parent.mkdir()
        self.original = b"\xef\xbb\xbf## Version: @project-version@\r\n## X-PreviousVersion: 1.7\r\nCore.lua\r\n"
        self.toc.write_bytes(self.original)
        self.git("add", ".")
        self.commit()

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.repo, check=True, capture_output=True)

    def commit(self):
        self.git("commit", "--allow-empty", "-qm", "test")

    def update(self, tag, success=True):
        result = subprocess.run(
            [sys.executable, str(SCRIPT), "--tag", tag], cwd=self.repo, capture_output=True, text=True
        )
        self.assertEqual(result.returncode == 0, success, result.stderr)
        return result.stdout

    def test_stable_tag_updates_only_fallback_preserving_bom_and_crlf(self):
        self.git("tag", "v1.8.0")
        self.assertIn("1.8.0-git", self.update("v1.8.0"))
        expected = self.original.replace(b"X-PreviousVersion: 1.7", b"X-PreviousVersion: 1.8.0")
        self.assertEqual(self.toc.read_bytes(), expected)
        self.assertIn("already matches", self.update("v1.8.0"))

    def test_unprefixed_tag_and_newer_main_commits(self):
        self.git("tag", "1.8")
        self.commit()
        self.assertIn("1.8-git", self.update("1.8"))

    def test_prerelease_does_not_advance_stable_fallback(self):
        for tag in ("v1.9-alpha.1", "1.9-beta", "1.9-rc.1", "invalid"):
            with self.subTest(tag=tag):
                self.assertIn("non-stable", self.update(tag))
                self.assertEqual(self.toc.read_bytes(), self.original)

    def test_stale_release_cannot_replace_newer_reachable_release(self):
        self.git("tag", "1.19")
        self.commit()
        self.git("tag", "1.8")
        self.update("1.8")
        expected = self.toc.read_bytes()
        self.assertIn("stale or unrelated", self.update("1.19"))
        self.assertEqual(self.toc.read_bytes(), expected)

    def test_release_on_unrelated_branch_does_not_update_main(self):
        self.git("tag", "1.7")
        self.git("branch", "side")
        self.commit()
        self.git("tag", "1.8")
        self.git("switch", "side")
        self.commit()
        self.git("tag", "9.0")
        self.git("switch", "-")
        self.assertIn("stale or unrelated", self.update("9.0"))
        self.assertEqual(self.toc.read_bytes(), self.original)

    def test_prerelease_tag_does_not_hide_latest_stable(self):
        self.git("tag", "1.8")
        self.commit()
        self.git("tag", "1.9-beta.1")
        self.assertIn("1.8-git", self.update("1.8"))

    def test_missing_or_duplicate_fallback_fails_without_writing(self):
        self.git("tag", "1.8")
        for source in (b"## Version: @project-version@\n", self.original + b"## X-PreviousVersion: 1.6\n"):
            with self.subTest(source=source):
                self.toc.write_bytes(source)
                self.update("1.8", success=False)
                self.assertEqual(self.toc.read_bytes(), source)


if __name__ == "__main__":
    unittest.main()
