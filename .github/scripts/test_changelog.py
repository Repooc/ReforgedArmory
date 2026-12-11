import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).with_name("changelog.py").resolve()
spec = importlib.util.spec_from_file_location("changelog", SCRIPT)
changelog = importlib.util.module_from_spec(spec)
spec.loader.exec_module(changelog)


class ChangelogTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.repo = Path(self.temp.name)
        self.git("init", "-q")
        self.git("config", "user.name", "Changelog Test")
        self.git("config", "user.email", "test@example.invalid")

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.repo, check=True, capture_output=True)

    def commit(self, subject):
        self.git("commit", "--allow-empty", "-qm", subject)

    def generate(self, tag=None):
        env = {key: value for key, value in os.environ.items() if not key.startswith("GITHUB_")}
        env.update({
            "GITHUB_REF_TYPE": "tag" if tag else "branch",
            "GITHUB_REF_NAME": tag or "main",
            "GITHUB_REPOSITORY": "Repooc/ReforgedArmory",
            "GITHUB_OUTPUT": str(self.repo / "outputs"),
        })
        result = subprocess.run([sys.executable, str(SCRIPT)], cwd=self.repo, env=env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        return (self.repo / "CHANGELOG.md").read_text(encoding="utf-8")

    def test_allowlist_scopes_duplicates_and_breaking_changes(self):
        notes = changelog.notes_from_subjects([
            "feat: add preset", "feat: add preset", "fix(nameplates): show buffs",
            "perf!: refresh faster", "fix(internal): update harness",
            "feat(INTERNAL): infrastructure", "docs: setup", "chore: tooling",
            "refactor: rearrange code", "unprefixed change",
        ])
        self.assertEqual(notes.count("add preset"), 1)
        self.assertIn("### Added", notes)
        self.assertIn("### Fixed\n- show buffs", notes)
        self.assertIn("**Breaking change:** refresh faster", notes)
        self.assertNotIn("harness", notes)
        self.assertNotIn("infrastructure", notes)
        self.assertNotIn("setup", notes)
        self.assertNotIn("unprefixed", notes)

    def test_first_release_includes_history(self):
        self.commit("feat: add filters")
        self.commit("docs: readme")
        self.git("tag", "v0.1.0")
        notes = self.generate("v0.1.0")
        self.assertIn("add filters", notes)
        self.assertNotIn("readme", notes)

    def test_previous_annotated_tag_excludes_old_changes(self):
        self.commit("feat: old feature")
        self.git("tag", "-am", "Initial release", "0.1.0")
        self.commit("fix: restore buffs")
        self.git("tag", "0.2.0")
        notes = self.generate("0.2.0")
        self.assertIn("restore buffs", notes)
        self.assertNotIn("old feature", notes)

    def test_branch_uses_latest_reachable_version_not_unrelated_tag(self):
        self.commit("feat: old feature")
        self.git("tag", "0.1.0")
        self.commit("fix: new fix")
        self.git("tag", "checkpoint")
        notes = self.generate()
        self.assertIn("Development", notes)
        self.assertIn("new fix", notes)
        self.assertNotIn("old feature", notes)
        self.assertFalse((self.repo / "outputs").exists())

    def test_root_commit_can_be_first_release(self):
        self.commit("feat: first preset")
        self.git("tag", "0.1.0")
        self.assertIn("first preset", self.generate("0.1.0"))

    def test_no_matching_commits_has_maintenance_note(self):
        self.commit("feat: initial")
        self.git("tag", "0.1.0")
        self.commit("chore: update packaging")
        self.git("tag", "0.1.1")
        self.assertIn("Maintenance release.", self.generate("0.1.1"))


if __name__ == "__main__":
    unittest.main()
