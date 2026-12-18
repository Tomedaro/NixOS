"""Exercise the real QML model against isolated Hyprland IPC peers, never the desktop.

Run with QUICKSHELL_BINARY pointing to the pinned quickshell executable; hyprctl
must be on PATH. Only Python's standard library is required.
"""

import copy
import json
import os
import queue
import shutil
import socket
import subprocess
import tempfile
import threading
import time
import unittest
from pathlib import Path

GALLERY = Path(os.environ.get("INSTRUMENT_SOURCE", Path(__file__).resolve().parents[1]))


def monitor(name, number, workspace, scale=1):
    return {
        "id": number,
        "name": name,
        "width": 1920,
        "height": 1080,
        "scale": scale,
        "focused": number == 0,
        "activeWorkspace": {"address": workspace, "name": workspace},
        "specialWorkspace": {"address": "", "name": ""},
    }


def workspace(address, name, output, number=None):
    row = {"address": address, "name": name, "monitor": output, "ispersistent": True}
    if number is not None:
        row["id"] = number
    return row


class IpcPeer:
    """Local sockets implement only the two read commands used by the model."""

    def __init__(self, runtime):
        directory = Path(runtime) / "hypr" / "phase2-test"
        directory.mkdir(parents=True)
        self.monitors = [monitor("eDP-1", 0, "1"), monitor("HDMI-A-1", 1, "4", 4 / 3)]
        self.workspaces = [
            workspace("1", "1", "eDP-1", 1),
            workspace("4", "4", "HDMI-A-1", 4),
            workspace("special:notes", "special:notes", "HDMI-A-1"),
        ]
        self.requests = []
        self.events = []
        self.connections = 0
        self.invalid = False
        self.fragment = False
        self.hold = None
        self.held_request = threading.Event()
        self.stop = threading.Event()
        self.lock = threading.Lock()
        self.listeners = []
        for filename, handler in (
            (".socket.sock", self.request),
            (".socket2.sock", self.event),
        ):
            listener = socket.socket(socket.AF_UNIX)
            listener.bind(str(directory / filename))
            listener.listen()
            listener.settimeout(0.1)
            self.listeners.append(listener)
            threading.Thread(
                target=self.accept, args=(listener, handler), daemon=True
            ).start()

    def accept(self, listener, handler):
        while not self.stop.is_set():
            try:
                conn, _ = listener.accept()
            except TimeoutError:
                continue
            except OSError:
                return
            threading.Thread(target=handler, args=(conn,), daemon=True).start()

    def request(self, conn):
        with conn:
            command = conn.recv(4096).decode()
            with self.lock:
                self.requests.append(command)
                if command == "j/monitors":
                    data = copy.deepcopy(self.monitors)
                elif command == "j/workspaces":
                    data = copy.deepcopy(self.workspaces)
                else:
                    data = "unexpected request"
                invalid, fragment, hold = self.invalid, self.fragment, self.hold
            if hold is not None:
                self.held_request.set()
                hold.wait(5)
            payload = b"not json" if invalid else json.dumps(data).encode()
            try:
                if fragment:
                    for i in range(0, len(payload), 7):
                        conn.sendall(payload[i : i + 7])
                        time.sleep(0.001)
                else:
                    conn.sendall(payload)
            except OSError:
                pass  # The model legitimately cancels requests on disconnect/timeout.

    def event(self, conn):
        with self.lock:
            self.events.append(conn)
            self.connections += 1

    def send(self, event, fragment=False):
        payload = (event + "\n").encode()
        with self.lock:
            clients = list(self.events)
        for conn in clients:
            try:
                if fragment:
                    conn.sendall(payload[:5])
                    time.sleep(0.02)
                    conn.sendall(payload[5:])
                else:
                    conn.sendall(payload)
            except OSError:
                pass

    def disconnect(self):
        with self.lock:
            clients, self.events = self.events, []
        for conn in clients:
            try:
                conn.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass
            conn.close()

    def close(self):
        self.stop.set()
        if self.hold is not None:
            self.hold.set()
        self.disconnect()
        for listener in self.listeners:
            listener.close()


class HyprlandStateTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="instrument-state-")
        self.addCleanup(self.temporary.cleanup)
        self.peer = IpcPeer(self.temporary.name)
        self.addCleanup(self.peer.close)
        self.binary = os.environ.get("QUICKSHELL_BINARY") or shutil.which("quickshell")
        if not self.binary or not shutil.which("hyprctl"):
            self.fail(
                "Set QUICKSHELL_BINARY to pinned Quickshell; hyprctl must be on PATH"
            )
        self.messages = queue.Queue()
        self.output = []

    def start_model(self, with_session=True):
        entry = Path(self.temporary.name) / "observer.qml"
        entry.write_text(
            '''import Quickshell
import QtQuick
import "'''
            + GALLERY.as_uri()
            + """" as Gallery
Scope {
    Gallery.HyprlandState {
        onSnapshotChanged: console.log("STATE:" + JSON.stringify(snapshot))
    }
}
"""
        )
        environment = dict(
            os.environ,
            QT_QPA_PLATFORM="offscreen",
            QT_QUICK_BACKEND="software",
            XDG_RUNTIME_DIR=self.temporary.name,
            QS_NO_RELOAD_POPUP="1",
        )
        if with_session:
            environment["HYPRLAND_INSTANCE_SIGNATURE"] = "phase2-test"
        else:
            environment.pop("HYPRLAND_INSTANCE_SIGNATURE", None)
        self.process = subprocess.Popen(
            [self.binary, "--no-color", "--path", str(entry)],
            env=environment,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
        )
        self.addCleanup(self.stop_model)

        def collect():
            for line in self.process.stdout:
                self.output.append(line)
                if "STATE:" in line:
                    self.messages.put(json.loads(line.split("STATE:", 1)[1]))

        threading.Thread(target=collect, daemon=True).start()

    def stop_model(self):
        if self.process.poll() is None:
            self.process.terminate()
            try:
                self.process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait(timeout=3)
        self.process.stdout.close()

    def state(self, predicate, timeout=6):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            try:
                value = self.messages.get(
                    timeout=max(0.01, deadline - time.monotonic())
                )
            except queue.Empty:
                break
            if predicate(value):
                return value
        self.fail("No matching model transition. QML output:\n" + "".join(self.output))

    def ready(self, outputs=None):
        return self.state(
            lambda s: (
                s["status"] == "ready"
                and (outputs is None or len(s["monitors"]) == outputs)
            )
        )

    def test_identity_active_state_and_no_steady_polling(self):
        self.start_model()
        state = self.ready(2)
        self.assertEqual(
            [w["key"] for w in state["workspaces"]],
            ["address:1", "address:4", "address:special:notes"],
        )
        self.assertEqual(
            [w["active"] for w in state["workspaces"]], [True, True, False]
        )
        self.assertIsNone(state["workspaces"][2]["id"])
        self.assertEqual(state["monitors"][1]["scale"], 4 / 3)
        count = len(self.peer.requests)
        self.peer.send("activewindow>>irrelevant,title")
        time.sleep(1.2)
        self.assertEqual(len(self.peer.requests), count)
        self.assertEqual(set(self.peer.requests), {"j/monitors", "j/workspaces"})

    def test_disconnect_clears_and_reconnect_resnapshots(self):
        self.start_model()
        self.ready(2)
        self.peer.disconnect()
        state = self.state(lambda s: s["status"] == "unavailable")
        self.assertEqual((state["monitors"], state["workspaces"]), ([], []))
        with self.peer.lock:
            self.peer.monitors = [monitor("eDP-1", 0, "8")]
            self.peer.workspaces = [workspace("8", "8", "eDP-1", 8)]
        state = self.ready(1)
        self.assertEqual([w["name"] for w in state["workspaces"]], ["8"])
        self.assertGreaterEqual(self.peer.connections, 2)
        self.assertIsNone(self.process.poll())

    def test_monitor_remove_add_and_rename_events(self):
        self.start_model()
        self.ready(2)
        with self.peer.lock:
            self.peer.monitors.pop()
            self.peer.workspaces[1]["monitor"] = "eDP-1"
        self.peer.send("monitorremoved>>HDMI-A-1", fragment=True)
        state = self.ready(1)
        self.assertEqual(
            len(state["workspaces"]), 3
        )  # Includes an unassigned special workspace.
        with self.peer.lock:
            self.peer.monitors.append(monitor("HDMI-A-1", 1, "4", 1.5))
            self.peer.workspaces[0]["name"] = "notes <not markup>"
        self.peer.send("monitoraddedv2>>1,HDMI-A-1,display")
        state = self.ready(2)
        self.assertEqual(state["monitors"][1]["scale"], 1.5)
        self.assertEqual(state["workspaces"][0]["name"], "notes <not markup>")

    def test_invalid_and_fragmented_snapshots_recover(self):
        self.start_model()
        self.ready(2)
        self.peer.invalid = True
        self.peer.send("configreloaded>>")
        state = self.state(lambda s: s["status"] == "error")
        self.assertEqual((state["monitors"], state["workspaces"]), ([], []))
        self.peer.invalid, self.peer.fragment = False, True
        self.peer.send("renameworkspace>>1,notes")
        self.ready(2)
        self.peer.workspaces.append(copy.deepcopy(self.peer.workspaces[0]))
        self.peer.send("createworkspacev2>>1,1")
        self.state(lambda s: s["status"] == "error")

    def test_old_request_cannot_repopulate_after_disconnect(self):
        self.start_model()
        self.ready(2)
        held = threading.Event()
        self.peer.hold = held
        self.peer.send("configreloaded>>")
        self.assertTrue(self.peer.held_request.wait(timeout=2))
        self.peer.disconnect()
        self.state(lambda s: s["status"] == "unavailable")
        with self.peer.lock:
            self.peer.hold = None
            self.peer.monitors = []
            self.peer.workspaces = []
        self.ready(0)
        held.set()
        time.sleep(0.2)
        remaining = []
        while not self.messages.empty():
            remaining.append(self.messages.get_nowait())
        self.assertFalse(
            any(s["status"] == "ready" and s["monitors"] for s in remaining)
        )

    def test_no_session_is_unavailable_not_fake_ready(self):
        self.start_model(with_session=False)
        state = self.state(lambda s: s["status"] == "unavailable")
        self.assertEqual((state["monitors"], state["workspaces"]), ([], []))
        self.assertEqual(self.peer.requests, [])


if __name__ == "__main__":
    unittest.main()
