"""Read-only default audio status against hardware-free, private PipeWire.

INSTRUMENT_SOURCE selects packaged QML; QUICKSHELL_BINARY selects its runtime.
No WirePlumber policy daemon or host audio connection is used.
"""

import json
import os
import queue
import shutil
import subprocess
import tempfile
import threading
import time
import unittest
from pathlib import Path

SOURCE = Path(os.environ.get("INSTRUMENT_SOURCE", Path(__file__).resolve().parents[1]))
PW_CONFIG = """context.properties = { core.daemon = true core.name = pipewire-0 support.dbus = false }
context.spa-libs = { audio.convert.* = audioconvert/libspa-audioconvert support.* = support/libspa-support }
context.modules = [
 { name = libpipewire-module-protocol-native }
 { name = libpipewire-module-metadata }
 { name = libpipewire-module-spa-node-factory }
 { name = libpipewire-module-client-node }
 { name = libpipewire-module-access }
 { name = libpipewire-module-adapter }
]
context.objects = [
 { factory = spa-node-factory args = { factory.name = support.node.driver node.name = Dummy-Driver priority.driver = 20000 } }
 { factory = metadata args = { metadata.name = default metadata.values = [
   { key = default.audio.sink type = "Spa:String:JSON" value = { "name": "output-a" } }
   { key = default.audio.source type = "Spa:String:JSON" value = { "name": "input-a" } }
 ] } }
"""
for name, media_class in (
    ("output-a", "Audio/Sink"),
    ("output-b", "Audio/Sink"),
    ("input-a", "Audio/Source/Virtual"),
    ("input-b", "Audio/Source/Virtual"),
):
    PW_CONFIG += f""" {{ factory = adapter args = {{ factory.name = support.null-audio-sink
 node.name = {name} media.class = {media_class} node.virtual = true audio.position = [ FL FR ] }} }}
"""
PW_CONFIG += "]\n"


class AudioStatusTests(unittest.TestCase):
    def setUp(self):
        self.binary = os.environ.get("QUICKSHELL_BINARY") or shutil.which("quickshell")
        self.assertTrue(self.binary, "Set QUICKSHELL_BINARY to the packaged runtime")
        for binary in ("pipewire", "pw-dump", "pw-metadata", "wpctl"):
            self.assertTrue(shutil.which(binary), f"{binary} must be on PATH")
        temporary = tempfile.TemporaryDirectory(prefix="instrument-audio-status-")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        runtime = self.root / "runtime"
        runtime.mkdir(mode=0o700)
        self.environment = dict(
            os.environ,
            PIPEWIRE_RUNTIME_DIR=str(runtime),
            XDG_RUNTIME_DIR=str(runtime),
            QT_QPA_PLATFORM="offscreen",
            QT_QUICK_BACKEND="software",
            QS_NO_RELOAD_POPUP="1",
        )
        self.environment.pop("PIPEWIRE_REMOTE", None)
        self.config = self.root / "pipewire.conf"
        self.config.write_text(PW_CONFIG)
        self.logs = []
        self.messages = queue.Queue()
        self.processes = []
        self.readers = {}
        self.addCleanup(self.stop_all)
        self.start_server()

    def spawn(self, arguments):
        process = subprocess.Popen(
            arguments,
            env=self.environment,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
        )
        self.processes.append(process)

        def collect():
            for line in process.stdout:
                self.logs.append(line)
                if "STATE:" in line:
                    self.messages.put(json.loads(line.split("STATE:", 1)[1]))

        reader = threading.Thread(target=collect, daemon=True)
        self.readers[process] = reader
        reader.start()
        return process

    def stop(self, process):
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait(timeout=3)
        self.readers[process].join(timeout=2)
        process.stdout.close()

    def stop_all(self):
        for process in reversed(self.processes):
            self.stop(process)

    def command(self, *arguments):
        return subprocess.check_output(
            arguments,
            env=self.environment,
            text=True,
            stderr=subprocess.STDOUT,
            timeout=3,
        ).strip()

    def start_server(self):
        self.server = self.spawn(["pipewire", "-c", str(self.config)])
        deadline = time.monotonic() + 4
        while time.monotonic() < deadline:
            try:
                nodes = [
                    n
                    for n in json.loads(self.command("pw-dump"))
                    if n["type"] == "PipeWire:Interface:Node"
                ]
                self.ids = {
                    n["info"]["props"]["node.name"]: str(n["id"]) for n in nodes
                }
                if all(
                    name in self.ids
                    for name in ("output-a", "output-b", "input-a", "input-b")
                ):
                    return
            except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
                pass
            time.sleep(0.03)
        self.fail("Private audio graph failed to initialize:\n" + "".join(self.logs))

    def state(self, predicate):
        deadline = time.monotonic() + 5
        while time.monotonic() < deadline:
            try:
                state = self.messages.get(
                    timeout=max(0.01, deadline - time.monotonic())
                )
            except queue.Empty:
                break
            if predicate(state):
                return state
        self.fail("No matching audio status:\n" + "".join(self.logs))

    def start_model(self):
        self.entry = self.root / "observer.qml"
        self.entry.write_text(
            '''import Quickshell
import Quickshell.Io
import QtQuick
import "'''
            + (SOURCE / "bar").as_uri()
            + """" as Bar
Scope {
    Bar.AudioStatus { id: audio }
    property var observation: ({ outputReady: audio.outputReady, inputReady: audio.inputReady,
        output: audio.output ? audio.output.name : "", input: audio.input ? audio.input.name : "",
        volume: audio.outputVolume, inputVolume: audio.inputVolume, muted: audio.inputMuted,
        outputMuted: audio.outputMuted })
    onObservationChanged: console.log("STATE:" + JSON.stringify(observation))
    IpcHandler {
        target: "audio"
        function step(output: bool, delta: real): void { audio.adjustVolume(output, delta); }
        function mute(output: bool): void { audio.toggleMute(output); }
    }
}
"""
        )
        self.spawn([self.binary, "--no-color", "--path", str(self.entry)])

    def action(self, method, *arguments):
        self.command(
            self.binary,
            "--path",
            str(self.entry),
            "ipc",
            "call",
            "audio",
            method,
            *arguments,
        )

    def test_virtual_defaults_amplification_and_reconnect(self):
        self.command("wpctl", "set-volume", self.ids["output-a"], "1.25")
        self.command("wpctl", "set-volume", self.ids["input-a"], "0.35")
        self.command("wpctl", "set-mute", self.ids["input-a"], "1")
        self.start_model()
        state = self.state(
            lambda s: (
                s["outputReady"]
                and s["inputReady"]
                and s["muted"]
                and abs(s["volume"] - 1.25) < 0.01
                and abs(s["inputVolume"] - 0.35) < 0.01
            )
        )
        self.assertEqual((state["output"], state["input"]), ("output-a", "input-a"))
        self.assertIn("1.25", self.command("wpctl", "get-volume", self.ids["output-a"]))
        for kind in ("sink", "source"):
            self.command(
                "pw-metadata",
                "-n",
                "default",
                "0",
                f"default.audio.{kind}",
                json.dumps({"name": "output-b" if kind == "sink" else "input-b"}),
                "Spa:String:JSON",
            )
        self.command("wpctl", "set-volume", self.ids["output-b"], "0.60")
        state = self.state(
            lambda s: (
                s["outputReady"]
                and s["inputReady"]
                and s["output"] == "output-b"
                and s["input"] == "input-b"
                and abs(s["volume"] - 0.6) < 0.01
            )
        )
        self.assertFalse(state["muted"])
        self.assertAlmostEqual(state["inputVolume"], 1, places=2)
        self.stop(self.server)
        state = self.state(lambda s: not s["outputReady"] and not s["inputReady"])
        self.assertEqual((state["volume"], state["inputVolume"]), (0, 0))
        self.start_server()
        state = self.state(
            lambda s: (
                s["outputReady"]
                and s["inputReady"]
                and s["output"] == "output-a"
                and s["input"] == "input-a"
            )
        )
        self.assertAlmostEqual(state["volume"], 1, places=2)
        self.assertFalse(state["muted"])

    def test_volume_boundaries_mute_and_default_device_switch(self):
        self.command("wpctl", "set-volume", self.ids["output-a"], ".98")
        self.command("wpctl", "set-volume", self.ids["input-a"], ".01")
        self.start_model()
        self.state(
            lambda s: (
                s["outputReady"]
                and s["inputReady"]
                and abs(s["volume"] - 0.98) < 0.01
                and abs(s["inputVolume"] - 0.01) < 0.005
            )
        )
        self.action("step", "true", ".04")
        self.action("step", "false", "-.02")
        self.state(lambda s: abs(s["volume"] - 1) < 0.005 and s["inputVolume"] == 0)
        self.assertIn("1.00", self.command("wpctl", "get-volume", self.ids["output-a"]))
        self.assertIn("0.00", self.command("wpctl", "get-volume", self.ids["input-a"]))
        self.action("mute", "true")
        self.action("mute", "false")
        self.state(lambda s: s["outputMuted"] and s["muted"])
        self.assertIn(
            "MUTED", self.command("wpctl", "get-volume", self.ids["output-a"])
        )
        self.assertIn("MUTED", self.command("wpctl", "get-volume", self.ids["input-a"]))

        self.command("wpctl", "set-volume", self.ids["output-b"], ".40")
        self.command(
            "pw-metadata",
            "-n",
            "default",
            "0",
            "default.audio.sink",
            json.dumps({"name": "output-b"}),
            "Spa:String:JSON",
        )
        self.state(
            lambda s: s["output"] == "output-b" and abs(s["volume"] - 0.40) < 0.005
        )
        self.action("step", "true", ".04")
        self.state(
            lambda s: s["output"] == "output-b" and abs(s["volume"] - 0.44) < 0.005
        )
        self.assertIn("0.44", self.command("wpctl", "get-volume", self.ids["output-b"]))
        self.assertIn("1.00", self.command("wpctl", "get-volume", self.ids["output-a"]))


if __name__ == "__main__":
    unittest.main()
