#!/usr/bin/env python3
"""Session-scoped, serialized Hyprland keyboard layout controller."""

import fcntl
import hashlib
import json
import os
import socket
import socketserver
import subprocess
import sys
import tempfile
import threading
import time

POLICY = json.loads(os.environ.get("INSTRUMENT_KEYBOARD_POLICY", "{}"))
HYPRCTL = os.environ.get("INSTRUMENT_HYPRCTL", "hyprctl")
TIMEOUT = 3
CLIENT_TIMEOUT = 60


class KeyboardError(Exception):
    pass


class Hyprland:
    def run(self, *args):
        try:
            result = subprocess.run(
                [HYPRCTL, *args],
                capture_output=True,
                text=True,
                timeout=TIMEOUT,
                check=False,
            )
        except (OSError, subprocess.TimeoutExpired) as exc:
            raise KeyboardError(f"hyprctl failed: {exc}") from exc
        if result.returncode:
            raise KeyboardError(
                "hyprctl failed: %s" % (result.stderr.strip() or result.stdout.strip())
            )
        return result.stdout

    def devices(self):
        try:
            devices = json.loads(self.run("-j", "devices"))["keyboards"]
            if not isinstance(devices, list):
                raise TypeError("keyboards is not a list")
            return devices
        except (ValueError, KeyError, TypeError) as exc:
            raise KeyboardError(f"invalid Hyprland devices response: {exc}") from exc

    def index(self, device):
        index = device.get("active_layout_index")
        return index if type(index) is int else None

    def select(self, name, index):
        result = self.run("switchxkblayout", name, str(index)).strip()
        if result != "ok":
            raise KeyboardError(
                "cannot switch {}: {}".format(name, result or "empty response")
            )


class Controller:
    def __init__(self, policy, adapter, state_path):
        self.policy = policy
        self.adapter = adapter
        self.state_path = state_path
        self.lock = threading.RLock()
        self.changed = threading.Condition(self.lock)
        self.revision = 0
        self.snapshot = None
        self.profile = policy["defaultProfile"]
        self.profiles = {p["id"]: p for p in policy["profiles"]}
        try:
            with open(state_path, encoding="utf-8") as file:
                state = json.load(file)
            if state.get("activeProfile") in self.profiles:
                self.profile = state["activeProfile"]
        except (OSError, ValueError, TypeError, AttributeError):
            pass

    def persist(self):
        directory = os.path.dirname(self.state_path)
        fd, path = tempfile.mkstemp(prefix=".state-", dir=directory)
        try:
            with os.fdopen(fd, "w", encoding="utf-8") as file:
                json.dump({"activeProfile": self.profile}, file)
            os.replace(path, self.state_path)
        finally:
            if os.path.exists(path):
                os.unlink(path)

    def publish(self, status, message, devices):
        snapshot = {
            "status": status,
            "message": message,
            "activeProfile": self.profile,
            "label": self.profiles[self.profile]["short"],
            "profiles": self.policy["profiles"],
            "devices": devices,
        }
        if snapshot != self.snapshot:
            self.snapshot = snapshot
            self.revision += 1
            self.changed.notify_all()
        return snapshot

    def configuration_error(self, device):
        name = device.get("name", "")
        overrides = self.policy.get("devices", {}).get(name, {})
        profiles = self.policy["profiles"]
        expected = {
            "layout": [p["layout"] for p in profiles],
            "variant": [overrides.get(p["id"], p["variant"]) for p in profiles],
            "options": [part.strip() for part in self.policy["capsOptions"].split(",")],
        }
        for field, wanted in expected.items():
            value = device.get(field)
            if not isinstance(value, str):
                return "{}: missing XKB {} metadata".format(name or "keyboard", field)
            actual = [part.strip() for part in value.split(",")]
            if actual != wanted:
                return "{}: XKB {} mismatch (expected {}, got {})".format(
                    name or "keyboard", field, ",".join(wanted), value
                )
        return None

    def reconcile(self):
        # All calls, including event-driven reconciliation, hold this lock.
        with self.lock:
            expected = list(self.profiles).index(self.profile)
            errors = []
            try:
                devices = self.adapter.devices()
                if not devices:
                    raise KeyboardError("no keyboards reported by Hyprland")
                attempted = False
                for device in devices:
                    name = device.get("name")
                    if not name or self.configuration_error(device):
                        continue
                    if self.adapter.index(device) != expected:
                        attempted = True
                        try:
                            self.adapter.select(name, expected)
                        except KeyboardError as exc:
                            errors.append(str(exc))
                # Re-read after any attempted switch, including a failed one.
                if attempted:
                    devices = self.adapter.devices()
                if not devices:
                    errors.append("no keyboards reported by Hyprland")
                result = []
                for device in devices:
                    config_error = self.configuration_error(device)
                    index = self.adapter.index(device)
                    in_sync = (
                        bool(device.get("name"))
                        and not config_error
                        and index == expected
                    )
                    result.append(
                        {
                            "name": device.get("name", ""),
                            "active_keymap": device.get("active_keymap", ""),
                            "active_layout_index": index,
                            "expectedIndex": expected,
                            "inSync": in_sync,
                        }
                    )
                    if config_error:
                        errors.append(config_error)
                    elif not in_sync:
                        errors.append(
                            "{} did not reach layout {}".format(
                                device.get("name") or "keyboard", expected
                            )
                        )
                return self.publish(
                    "error" if errors else "ready", "; ".join(errors), result
                )
            except (KeyboardError, OSError, ValueError, KeyError) as exc:
                return self.publish("error", str(exc), [])

    def command(self, action, profile=None):
        with self.lock:
            if action == "next":
                ids = list(self.profiles)
                self.profile = ids[(ids.index(self.profile) + 1) % len(ids)]
            elif action == "select":
                if profile not in self.profiles:
                    return self.publish("error", f"unknown profile: {profile}", [])
                self.profile = profile
            elif action != "status":
                return self.publish("error", f"unknown command: {action}", [])
            if action != "status":
                try:
                    self.persist()
                except OSError as exc:
                    return self.publish(
                        "error", f"cannot persist keyboard state: {exc}", []
                    )
            return self.reconcile()


def runtime_paths():
    runtime = os.environ.get("XDG_RUNTIME_DIR")
    signature = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    if not runtime or not signature or "/" in signature or signature in (".", ".."):
        raise KeyboardError(
            "XDG_RUNTIME_DIR and a valid HYPRLAND_INSTANCE_SIGNATURE are required"
        )
    digest = hashlib.sha256(signature.encode()).hexdigest()[:24]
    directory = os.path.join(runtime, "instrument-keyboard-" + digest)
    os.makedirs(directory, mode=0o700, exist_ok=True)
    os.chmod(directory, 0o700)
    return directory, os.path.join(runtime, "hypr", signature, ".socket2.sock")


class Server(socketserver.ThreadingUnixStreamServer):
    daemon_threads = True
    allow_reuse_address = False

    def __init__(self, path, controller):
        self.controller = controller
        super().__init__(path, Handler)


class Handler(socketserver.StreamRequestHandler):
    def handle(self):
        self.request.settimeout(TIMEOUT)
        try:
            line = self.rfile.readline(8193)
            if not line or len(line) > 8192 or not line.endswith(b"\n"):
                return
            request = json.loads(line)
            if not isinstance(request, dict):
                return
            controller = self.server.controller
            action = request.get("action")
            if action == "watch":
                revision = -1
                while True:
                    with controller.changed:
                        if controller.revision == revision:
                            controller.changed.wait(timeout=15)
                        snapshot, revision = controller.snapshot, controller.revision
                    if snapshot is not None:
                        self.wfile.write(
                            (json.dumps(snapshot, ensure_ascii=False) + "\n").encode()
                        )
                        self.wfile.flush()
            else:
                snapshot = controller.command(action, request.get("profile"))
                self.wfile.write(
                    (json.dumps(snapshot, ensure_ascii=False) + "\n").encode()
                )
                self.wfile.flush()
        except (OSError, ValueError, TypeError):
            return


def event_loop(controller, event_path, stop):
    # Reconnect on IPC failure. Periodic discovery covers hotplug on versions
    # without a device event. A quiet-period debounce prevents our own layout
    # events from creating a feedback loop; discovery bounds continuous bursts.
    while not stop.is_set():
        try:
            with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
                sock.settimeout(1)
                sock.connect(event_path)
                pending = False
                last_event = 0
                last_scan = time.monotonic()
                buffer = b""
                while not stop.is_set():
                    try:
                        chunk = sock.recv(65536)
                        if not chunk:
                            break
                        buffer += chunk
                        if len(buffer) > 262144:
                            buffer = b""
                            pending = True
                            last_event = time.monotonic()
                        lines = buffer.split(b"\n")
                        buffer = lines.pop()
                        if any(
                            line.startswith((b"activelayout>>", b"configreloaded>>"))
                            for line in lines
                        ):
                            pending = True
                            last_event = time.monotonic()
                    except TimeoutError:
                        pass
                    now = time.monotonic()
                    if (pending and now - last_event >= 0.2) or now - last_scan >= 5:
                        controller.reconcile()
                        pending = False
                        last_scan = time.monotonic()
        except OSError:
            controller.reconcile()
            stop.wait(5)


def serve(directory, event_path):
    # Held until serve() returns; the flock lives as long as this handle.
    lockfile = open(os.path.join(directory, "lock"), "a+")  # noqa: SIM115
    try:
        fcntl.flock(lockfile, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError as exc:
        lockfile.close()
        raise KeyboardError("keyboard controller is already running") from exc
    path = os.path.join(directory, "socket")
    try:
        # Only the lock holder may remove a stale socket.
        try:
            os.unlink(path)
        except FileNotFoundError:
            pass
        controller = Controller(
            POLICY, Hyprland(), os.path.join(directory, "state.json")
        )
        controller.reconcile()
        server = Server(path, controller)
        os.chmod(path, 0o600)
        stop = threading.Event()
        thread = threading.Thread(
            target=event_loop, args=(controller, event_path, stop), daemon=True
        )
        thread.start()
        try:
            server.serve_forever(poll_interval=0.5)
        finally:
            stop.set()
            server.server_close()
    finally:
        try:
            os.unlink(path)
        except FileNotFoundError:
            pass
        lockfile.close()


def unavailable(message):
    return {
        "status": "unavailable",
        "message": message,
        "activeProfile": None,
        "label": "",
        "profiles": POLICY.get("profiles", []),
        "devices": [],
    }


def main(argv):
    if (
        not argv
        or (argv[0] == "select" and len(argv) != 2)
        or (argv[0] != "select" and len(argv) != 1)
        or argv[0] not in ("next", "select", "status", "watch", "serve")
    ):
        print(
            "usage: instrument-keyboard next|select ID|status|watch|serve",
            file=sys.stderr,
        )
        return 2
    try:
        directory, event_path = runtime_paths()
        if argv[0] == "serve":
            serve(directory, event_path)
            return 0
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
            sock.settimeout(CLIENT_TIMEOUT)
            sock.connect(os.path.join(directory, "socket"))
            request = {"action": argv[0]}
            if len(argv) == 2:
                request["profile"] = argv[1]
            sock.sendall((json.dumps(request) + "\n").encode())
            if argv[0] == "watch":
                sock.settimeout(None)
            with sock.makefile("r", encoding="utf-8") as stream:
                for line in stream:
                    snapshot = json.loads(line)
                    print(json.dumps(snapshot, ensure_ascii=False), flush=True)
                    if argv[0] != "watch":
                        return 0 if snapshot.get("status") == "ready" else 1
            raise KeyboardError("keyboard controller disconnected")
    except (OSError, ValueError, KeyboardError) as exc:
        if argv[0] == "serve":
            print(f"keyboard controller: {exc}", file=sys.stderr)
        else:
            print(
                json.dumps(
                    unavailable(f"keyboard controller unavailable: {exc}"),
                    ensure_ascii=False,
                ),
                flush=True,
            )
        return 1


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except KeyboardInterrupt:
        sys.exit(0)
