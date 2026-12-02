"""Exercise the handoff with an isolated registry, compositor and process table."""

from contextlib import ExitStack
from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
import json
import os
from pathlib import Path
from subprocess import CompletedProcess
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from unittest.mock import patch

loader = SourceFileLoader("replacement", str(Path(__file__).resolve().parents[1] / "scripts/replace-omarchy"))
supervisor = module_from_spec(spec_from_loader(loader.name, loader))
loader.exec_module(supervisor)

SESSION = "test-hypr"
DISPLAY = "wayland-test"
RESERVATION = [40, 15, 15, 15]


class ReplacementTest(unittest.TestCase):
    def setUp(self):
        stack = ExitStack()
        self.addCleanup(stack.close)
        self.root = Path(stack.enter_context(TemporaryDirectory()))
        stack.enter_context(patch.dict(os.environ, {
            "WAYLAND_DISPLAY": DISPLAY, "HYPRLAND_INSTANCE_SIGNATURE": SESSION,
            "XDG_RUNTIME_DIR": str(self.root),
        }, clear=True))
        self.journal = self.root / "replacement.json"
        self.launches = []
        self.kills = []
        self.starts = 0
        self.ready_calls = 0
        self.pending = 0
        self.failed_start = False
        self.original = self.entry(os.getpid(), "original", supervisor.OMARCHY_CONFIG)
        self.foreign = self.entry(300001, "foreign-shell", supervisor.OMARCHY_CONFIG, display="wayland-other")
        self.foreign_limbus = self.entry(300002, "foreign-limbus", supervisor.CONFIG, session="other-hypr")
        self.entries = [self.original, self.foreign, self.foreign_limbus]

        check_process = supervisor.session_process
        for name, substitute in {
            "session_process": lambda proc, session, display: check_process(self.root / proc.name, session, display),
            "check_display": lambda *_: None,
            "checked_launcher": lambda omarchy: omarchy / "bin/omarchy-launch-shell",
            "launchers": lambda *_: [os.getppid()] if self.original in self.entries else [],
            "run": self.command,
            "monitors": lambda: {"test": RESERVATION if self.limbus else [0] * 4},
            "layers": self.layers,
        }.items():
            stack.enter_context(patch.object(supervisor, name, substitute))
        stack.enter_context(patch.object(supervisor.Path, "is_file", return_value=True))
        stack.enter_context(patch.object(supervisor.subprocess, "Popen", self.spawn))
        stack.enter_context(patch.object(supervisor.subprocess, "run", lambda command, **_: CompletedProcess(command, 1)))
        stack.enter_context(patch.object(supervisor.signal, "signal"))
        clock = iter(range(0, 1000, 3))
        stack.enter_context(patch.object(supervisor.time, "monotonic", lambda: next(clock)))
        stack.enter_context(patch.object(supervisor.time, "sleep"))
        self.limbus = None

    def entry(self, pid, identity, config, *, display=DISPLAY, session=SESSION):
        proc = self.root / str(pid)
        proc.mkdir(exist_ok=True)
        (proc / "environ").write_bytes(
            f"WAYLAND_DISPLAY={display}\0HYPRLAND_INSTANCE_SIGNATURE={session}\0XDG_RUNTIME_DIR={self.root}\0".encode())
        return {"pid": pid, "id": identity, "config_path": str(config)}

    def command(self, *args, **_):
        if args == ("quickshell", "list", "-a", "-j"):
            return json.dumps(self.entries)
        if args[:2] == ("quickshell", "kill"):
            self.assertEqual(args[2], "-i")
            entry = next(entry for entry in self.entries if entry["id"] == args[3])
            self.kills.append(entry["id"])
            self.entries.remove(entry)
            return ""
        if args[:2] == ("quickshell", "ipc"):
            self.assertEqual(args[2], "-i")
            target, method = args[-2:]
            if (target, method) == ("limbus", "outputs"):
                self.assertEqual(args[3], "preflight")
                return json.dumps({"test": RESERVATION})
            self.assertEqual(args[3], self.original["id"])
            if (target, method) == ("lock", "status"):
                return json.dumps(dict.fromkeys(("locked", "requested", "pending", "sessionLocked", "secure"), False))
            self.assertEqual((target, method), ("shell", "desktopReady"))
            self.assertTrue(self.journal.exists())
            self.ready_calls += 1
            return "true" if self.ready_calls > self.pending else "false"
        self.assertEqual(args[:2], ("hyprctl", "dispatch"))
        self.assertIn(f"WAYLAND_DISPLAY={DISPLAY}", args[2])
        self.assertIn(f"HYPRLAND_INSTANCE_SIGNATURE={SESSION}", args[2])
        self.starts += 1
        self.entries.append(self.original)
        return "ok"

    def spawn(self, _command, *, env, start_new_session):
        self.launches.append(env["LIMBUS_THEME"])
        self.assertTrue(start_new_session)
        preflight = env.get("LIMBUS_PREFLIGHT") == "1"
        self.assertEqual(env.get("LIMBUS_TRAY"), "0" if preflight else "1")
        self.assertEqual(env.get("LIMBUS_REPLACING"), None if preflight else "1")
        entry = self.entry(300003, "preflight" if preflight else "limbus", supervisor.CONFIG)
        status = 7 if not preflight and self.failed_start else None
        if status is None:
            self.entries.append(entry)
            if not preflight:
                self.limbus = entry

        def wait(timeout=None):
            if entry in self.entries:
                self.entries.remove(entry)
            self.limbus = None
            return 0 if preflight else 7

        return SimpleNamespace(pid=entry["pid"], returncode=status, poll=lambda: status,
                               wait=wait, terminate=lambda: None)

    def layers(self):
        if not self.limbus:
            return {}
        pid = self.limbus["pid"]
        return {"test": {"1": [{"pid": pid, "namespace": "limbus-reservation"}] * 4,
                         "2": [{"pid": pid, "namespace": "limbus-solid"}]}}

    def replacement(self):
        supervisor.replace(SimpleNamespace(build="release"), SESSION, self.journal)

    def state(self):
        state = {"display": DISPLAY, "omarchy": str(supervisor.OMARCHY), "restore": True}
        self.journal.write_text(json.dumps(state), encoding="utf-8")
        return state

    def assert_restored(self):
        self.assertCountEqual(self.entries, [self.original, self.foreign, self.foreign_limbus])
        self.assertFalse(self.journal.exists())

    def test_failed_start_restores_original(self):
        self.failed_start = True
        with self.assertRaisesRegex(RuntimeError, "exited during startup"):
            self.replacement()
        self.assertEqual(self.launches, ["omarchy", "omarchy"])
        self.assertEqual(self.kills, ["preflight", "original"])
        self.assertEqual(self.starts, 1)
        self.assert_restored()

    def test_unexpected_exit_restores_original(self):
        with patch.dict(os.environ, {"LIMBUS_THEME": "standalone"}):
            with self.assertRaisesRegex(RuntimeError, "Limbus exited with status 7"):
                self.replacement()
        self.assertEqual(self.launches, ["standalone", "standalone"])
        self.assertEqual(self.starts, 1)
        self.assert_restored()

    def test_registered_original_must_become_ready(self):
        self.pending = 1
        state = self.state()
        state["limbus"] = self.foreign_limbus
        supervisor.restore(state, self.journal, SESSION)
        self.assertEqual(self.ready_calls, 2)
        self.assertEqual(self.starts, 0)
        self.assertEqual(self.kills, [])
        self.assert_restored()

    def test_unready_original_keeps_journal(self):
        self.pending = 100
        state = self.state()
        with self.assertRaisesRegex(RuntimeError, "desktop readiness"):
            supervisor.restore(state, self.journal, SESSION)
        self.assertEqual(json.loads(self.journal.read_text()), state)
        self.assertEqual(self.starts, 0)

    def test_unverifiable_candidate_fails_closed(self):
        (self.root / str(self.original["pid"]) / "environ").write_bytes(b"WAYLAND_DISPLAY=wayland-test\0")
        state = self.state()
        with self.assertRaisesRegex(RuntimeError, "Could not verify session ownership"):
            supervisor.restore(state, self.journal, SESSION)
        self.assertTrue(self.journal.exists())
        self.assertEqual(self.kills, [])


if __name__ == "__main__":
    unittest.main()
