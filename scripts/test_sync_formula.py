"""Tests of `sync_formula.py check-drift` with two made-up publishers. Run: uv run --no-project scripts/test_sync_formula.py"""

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("sync_formula.py")
NAMES = ("acorn", "ferry")


def template(name: str, install: str) -> str:
    return f'class {name.title()} < Formula\n  url "{{{{URL}}}}"\n  sha256 "{{{{SHA256}}}}"\n  {install}\nend\n'


def formula(name: str, tag: str, install: str) -> str:
    url = f"https://github.com/someone/{name}/archive/refs/tags/{tag}.tar.gz"
    return template(name, install).replace("{{URL}}", url).replace("{{SHA256}}", "0" * 64)


class CheckDrift(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.tap = self.root / "tap"
        (self.tap / "Formula").mkdir(parents=True)
        for name in NAMES:
            self.publish(name, "old")
            self.sync(name, "v1", "old")
        manifest = {name: {"repository": f"someone/{name}", "template_path": f".homebrew/{name}.rb", "template_ref": "main"} for name in NAMES}
        (self.tap / "formula-sync.json").write_text(json.dumps({"formulae": manifest}))
        self.git("init", "-q")
        self.commit()

    def publish(self, name: str, install: str) -> None:
        path = self.root / "publishers" / name / ".homebrew" / f"{name}.rb"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(template(name, install))

    def sync(self, name: str, tag: str, install: str) -> None:
        (self.tap / "Formula" / f"{name}.rb").write_text(formula(name, tag, install))

    def git(self, *command: str) -> None:
        env = {**os.environ, "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1"}
        subprocess.run(["git", "-C", str(self.tap), "-c", "user.name=t", "-c", "user.email=t@localhost", *command], check=True, env=env)

    def commit(self) -> None:
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "change")

    def check(self, *more: str) -> subprocess.CompletedProcess[str]:
        command = [sys.executable, str(SCRIPT), "--manifest", str(self.tap / "formula-sync.json"), "check-drift"]
        command += ["--tap-dir", str(self.tap), "--publishers-root", str(self.root / "publishers"), *more]
        return subprocess.run(command, capture_output=True, text=True)

    def test_two_releases_at_once_do_not_block_each_other(self) -> None:
        for name in NAMES:
            self.publish(name, "new")
        self.sync("acorn", "v2", "new")
        self.commit()
        one = self.check("--changed-since", "HEAD^1")
        self.assertEqual(one.returncode, 0, one.stderr)
        self.assertIn("passed for 1 formulae", one.stdout)

        # `main` still sees that the other one is behind.
        for everything in (self.check(), self.check("--changed-since", "")):
            self.assertEqual(everything.returncode, 1)
            self.assertIn("ferry formula has drifted", everything.stderr)
            self.assertNotIn("acorn formula has drifted", everything.stderr)

    def test_a_formula_edited_by_hand_fails(self) -> None:
        self.sync("ferry", "v1", "by hand")
        self.commit()
        result = self.check("--changed-since", "HEAD^1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("ferry formula has drifted", result.stderr)

    def test_a_change_of_the_manifest_counts(self) -> None:
        self.publish("ferry", "new")
        path = self.tap / "formula-sync.json"
        path.write_text(path.read_text().replace('"someone/ferry"', '"someone/else"'))
        self.commit()
        self.assertEqual(self.check("--changed-since", "HEAD^1").returncode, 1)


if __name__ == "__main__":
    unittest.main()
