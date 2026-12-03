"""Exercise the Quickshell server and Limbus history on a private D-Bus session."""

import ast
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time


SERVICE = "org.freedesktop.Notifications"
PATH = "/org/freedesktop/Notifications"


def run(*arguments):
    return subprocess.check_output(arguments, text=True, stderr=subprocess.PIPE, timeout=4).strip()


def eventually(check):
    deadline = time.monotonic() + 4
    while time.monotonic() < deadline:
        try:
            if value := check():
                return value
        except (subprocess.CalledProcessError, json.JSONDecodeError):
            pass
        time.sleep(0.05)
    raise AssertionError(f"Timed out waiting for {check.__name__}")


def test(qs, gdbus, repo, temp):
    fixture = temp / "notification_fixture.qml"
    fixture.write_text((repo / "tests/notification_fixture.qml").read_text().replace('import "../qml"\n', ""))
    for name in ("NotificationState.qml", "NotificationEntry.qml"):
        shutil.copyfile(repo / "qml" / name, temp / name)
    children = []

    def start(config, **settings):
        label = f"shell-{len(children)}"
        with (temp / f"{label}.log").open("w") as log:
            process = subprocess.Popen([qs, "-n", "-p", str(config)],
                                       env=dict(os.environ, **settings), stdout=log, stderr=subprocess.STDOUT)
        children.append(process)
        return process

    def stop(process):
        if process.poll() is None:
            process.terminate()
            process.wait(timeout=4)

    def bus(method, *args):
        return run(gdbus, "call", "--session", "--dest", "org.freedesktop.DBus", "--object-path",
                   "/org/freedesktop/DBus", "--method", f"org.freedesktop.DBus.{method}", SERVICE, *args)

    def call(method, *args):
        return run(gdbus, "call", "--session", "--dest", SERVICE, "--object-path",
                   PATH, "--method", f"{SERVICE}.{method}", *args)

    def ipc(method, *args):
        return run(qs, "ipc", "-p", str(fixture), "call", "test", method, *args)

    def status():
        return json.loads(ipc("status"))

    def notify(summary, *, replace=0, timeout=0, actions=False, hints="{}"):
        result = call("Notify", "Fixture", str(replace), "utilities-terminal", summary, "<b>plain text</b>",
                      "['default', 'Open']" if actions else "[]", hints, str(timeout))
        return int(re.fullmatch(r"\(uint32 (\d+),\)", result)[1])

    try:
        # Even with notifications and tray explicitly requested, hidden startup claims neither service.
        preflight = start(repo / "qml/shell.qml", LIMBUS_PREFLIGHT="1", LIMBUS_NOTIFICATIONS="1", LIMBUS_TRAY="1")
        def preflight_ipc(target, method):
            return run(qs, "ipc", "-p", str(repo / "qml/shell.qml"), "call", target, method)

        eventually(lambda: json.loads(preflight_ipc("settings", "status"))["ready"])
        assert preflight_ipc("settings", "open") == ""
        assert preflight_ipc("settings", "reset") == "false"
        assert not (Path(os.environ["XDG_CONFIG_HOME"]) / "limbus").exists()
        assert bus("NameHasOwner") == "(false,)"
        assert "org.kde.StatusNotifierWatcher" not in run(
            gdbus, "call", "--session", "--dest", "org.freedesktop.DBus", "--object-path",
            "/org/freedesktop/DBus", "--method", "org.freedesktop.DBus.ListNames")
        stop(preflight)

        owner = temp / "owner.qml"
        owner.write_text("import Quickshell\nimport Quickshell.Services.Notifications\n"
                         "ShellRoot { NotificationServer {} }\n")
        foreign = start(owner)
        previous = ast.literal_eval(eventually(lambda: bus("GetNameOwner")))[0]
        shell = start(fixture)
        initial = eventually(status)
        assert not initial["available"] and ast.literal_eval(bus("GetNameOwner"))[0] == previous
        stop(foreign)
        eventually(lambda: status()["available"])

        signal_log = temp / "signals.log"
        with signal_log.open("w") as log:
            monitor = subprocess.Popen([gdbus, "monitor", "--session", "--dest", SERVICE],
                                       stdout=log, stderr=subprocess.STDOUT)
        children.append(monitor)
        eventually(lambda: "owned by" in signal_log.read_text())

        first = notify("Original", actions=True)
        assert status()["count"] == 1
        assert notify("Replacement", replace=first, timeout=1000, actions=True) == first
        eventually(lambda: status()["summary"] == "Replacement")
        assert status()["active"] == 1
        eventually(lambda: status()["reason"] == 1)
        ipc("invoke")
        assert status()["active"] == 0

        resident = notify("Resident", actions=True, hints="{'resident': <true>}")
        ipc("invoke")
        assert status()["active"] == 1
        ipc("dismiss")
        eventually(lambda: status()["reason"] == 2)

        transient = notify("Transient", hints="{'transient': <true>}")
        call("CloseNotification", str(transient))
        eventually(lambda: status()["count"] == 2)
        ordinary = notify("Explicit close")
        call("CloseNotification", str(ordinary))
        eventually(lambda: status()["reason"] == 3)
        signals = eventually(lambda: signal_log.read_text() if f"uint32 {ordinary}, uint32 3" in signal_log.read_text() else "")
        assert f"uint32 {first}, uint32 1" in signals
        assert f"uint32 {resident}, 'default'" in signals
        assert f"uint32 {resident}, uint32 2" in signals

        critical = notify("Critical", timeout=250, actions=True, hints="{'urgency': <byte 2>}")
        time.sleep(0.35)
        assert status()["summary"] == "Critical" and status()["active"] == 1
        call("CloseNotification", str(critical))
        eventually(lambda: status()["reason"] == 3)

        later = notify("Interacting", timeout=350, actions=True, hints="{'resident': <true>}")
        ipc("interact", "true")
        time.sleep(0.45)
        assert status()["active"] == 1
        ipc("invoke")
        eventually(lambda: f"uint32 {later}, 'default'" in signal_log.read_text())
        ipc("interact", "false")
        eventually(lambda: status()["reason"] == 1)

        closed = notify("Close during interaction", timeout=5000, actions=True)
        ipc("interact", "true")
        call("CloseNotification", str(closed))
        eventually(lambda: status()["reason"] == 3)

        pinned = notify("Bounded critical", hints="{'urgency': <byte 2>}")
        for index in range(50):
            notify(f"Bounded {index}")
        assert status()["count"] == 48
        call("CloseNotification", str(pinned))
        notify("x" * 800)
        assert len(status()["summary"]) == 240
        notify("Inline pixels", hints="{'image-data': <(1, 1, 4, true, 8, 4, [byte 255, 0, 0, 255])>}")
        eventually(lambda: status()["reason"] == 1)
        ipc("clear")
        assert status()["count"] == 0

        stop(shell)
        eventually(lambda: bus("NameHasOwner") == "(false,)")
    except Exception:
        for log in sorted(temp.glob("*.log")):
            print(f"{log.name}\n{log.read_text()}", file=sys.stderr)
        raise
    finally:
        for process in reversed(children):
            stop(process)


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "--child":
        _, _, qs, gdbus, source, temp = sys.argv
        test(qs, gdbus, Path(source), Path(temp))
        return

    _, qs, gdbus, dbus_session, source, imports = sys.argv
    with tempfile.TemporaryDirectory(prefix="limbus-notifications-") as directory:
        temp = Path(directory)
        config = temp / "dbus.conf"
        config.write_text('<busconfig><type>session</type><listen>unix:tmpdir=/tmp</listen>'
                          '<policy context="default"><allow send_destination="*" eavesdrop="true"/>'
                          '<allow eavesdrop="true"/><allow own="*"/></policy></busconfig>')
        env = dict(os.environ, XDG_RUNTIME_DIR=directory, XDG_STATE_HOME=str(temp / "state"),
                   XDG_CACHE_HOME=str(temp / "cache"), XDG_CONFIG_HOME=str(temp / "config"),
                   XDG_DATA_HOME=str(temp / "data"), QT_QPA_PLATFORM="offscreen", QML_IMPORT_PATH=imports,
                   QS_DISABLE_CRASH_HANDLER="1", QS_DISABLE_FILE_WATCHER="1",
                   DBUS_SYSTEM_BUS_ADDRESS=f"unix:path={temp}/no-system-bus")
        for variable in ("DISPLAY", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE",
                         "LIMBUS_PREFLIGHT", "LIMBUS_REPLACING", "LIMBUS_NOTIFICATIONS", "LIMBUS_TRAY"):
            env.pop(variable, None)
        subprocess.run([dbus_session, f"--config-file={config}", "--", sys.executable, __file__,
                        "--child", qs, gdbus, source, directory], check=True, env=env)


if __name__ == "__main__":
    main()
