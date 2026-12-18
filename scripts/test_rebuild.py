"""CLI failure and serialization regressions; never activates the host."""

import fcntl
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("singularity-rebuild.sh")


class RebuildTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        self.home = root / "home"
        self.home.mkdir()
        self.state = root / "state"
        self.state.mkdir()
        runtime = root / "runtime"
        runtime.mkdir()
        binaries = root / "bin"
        binaries.mkdir()
        self.flake = root / "NixOS"
        self.flake.mkdir()
        (self.flake / "flake.nix").write_text("{}")
        for name, body in {
            "nh": '''if [ -n "${NH_MARKER:-}" ]; then : > "$NH_MARKER"; fi
if [ -n "${NH_LOCK_CONTENTS:-}" ]; then printf '%s' "$NH_LOCK_CONTENTS" > "$REBUILD_FLAKE/flake.lock"; fi
exit "$NH_STATUS"''',
            "systemctl": 'case "$1" in is-active) exit 1;; is-failed) exit 1;; *) exit 2;; esac',
            "journalctl": "exit 0",
        }.items():
            executable = binaries / name
            executable.write_text("#!/bin/sh\n" + body + "\n")
            executable.chmod(0o755)
        self.env = dict(
            os.environ,
            PATH=str(binaries) + os.pathsep + os.environ["PATH"],
            HOME=str(self.home),
            XDG_STATE_HOME=str(self.state),
            REBUILD_FLAKE=str(self.flake),
            REBUILD_USER="fixture",
            XDG_RUNTIME_DIR=str(runtime),
            NH_STATUS="0",
        )
        self.env = {
            key: value
            for key, value in self.env.items()
            if not key.startswith("HYPRLAND_")
        }
        self.env.pop("NH_MARKER", None)
        self.env.pop("NH_LOCK_CONTENTS", None)
        self.lock = runtime / "nixos-rebuild.lock"
        self.flake_lock = self.flake / "flake.lock"
        self.backups = self.state / "singularity" / "update-backups"

    def invoke(self, *args, **environment):
        return subprocess.run(
            ["bash", str(SCRIPT), *args],
            env=dict(self.env, **environment),
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )

    def test_nh_failure_preserves_nonzero_status(self):
        result = self.invoke(NH_STATUS="42")
        self.assertEqual(result.returncode, 42)

    def test_failed_home_activation_fails_even_when_nh_succeeds(self):
        result = self.invoke(NH_STATUS="0")
        self.assertEqual(result.returncode, 1)

    def test_existing_rebuild_lock_prevents_second_operation(self):
        with self.lock.open("w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            result = self.invoke(NH_STATUS="42")
        self.assertEqual(result.returncode, 1)

    def test_option_like_input_is_rejected_before_operation(self):
        marker = self.home / "nh-invoked"
        original = b"dirty lock contents\n"
        self.flake_lock.write_bytes(original)
        result = self.invoke("--update", "--other", NH_MARKER=str(marker))
        self.assertEqual(result.returncode, 2)
        self.assertFalse(marker.exists())
        self.assertEqual(self.flake_lock.read_bytes(), original)
        self.assertEqual(list(self.backups.glob("flake.lock.*")), [])

    def test_update_backs_up_dirty_lock_verbatim(self):
        original = b'{"dirty": true}\n\x00\xff'
        self.flake_lock.write_bytes(original)
        result = self.invoke("--update", NH_STATUS="42")
        self.assertEqual(result.returncode, 42)
        backups = list(self.backups.glob("flake.lock.*"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_bytes(), original)
        self.assertEqual(self.flake_lock.read_bytes(), original)

    def test_failed_update_does_not_restore_concurrently_changed_lock(self):
        original = b"original dirty lock\n"
        changed = b"concurrently changed lock"
        self.flake_lock.write_bytes(original)
        result = self.invoke(
            "--update", NH_STATUS="42", NH_LOCK_CONTENTS=changed.decode()
        )
        self.assertEqual(result.returncode, 42)
        self.assertEqual(self.flake_lock.read_bytes(), changed)
        backups = list(self.backups.glob("flake.lock.*"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_bytes(), original)

    def test_failed_home_activation_after_update_is_failure(self):
        result = self.invoke("--update", NH_STATUS="0")
        self.assertEqual(result.returncode, 1)

    def test_rebuild_lock_prevents_update(self):
        original = b"lock before update\n"
        self.flake_lock.write_bytes(original)
        marker = self.home / "nh-invoked"
        with self.lock.open("w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            result = self.invoke("--update", NH_STATUS="42", NH_MARKER=str(marker))
        self.assertEqual(result.returncode, 1)
        self.assertFalse(marker.exists())
        self.assertEqual(self.flake_lock.read_bytes(), original)
        self.assertEqual(list(self.backups.glob("flake.lock.*")), [])


if __name__ == "__main__":
    unittest.main()
