import importlib.util
import os
import unittest
from pathlib import Path

SOURCE = Path(os.environ.get("INSTRUMENT_SOURCE", Path(__file__).resolve().parents[1]))
spec = importlib.util.spec_from_file_location(
    "privacy_status", SOURCE / "bar" / "privacy-status.py"
)
privacy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(privacy)


def node(node_id, media_class, state="running", **properties):
    return {
        "id": node_id,
        "type": "PipeWire:Interface:Node",
        "info": {"state": state, "props": {"media.class": media_class, **properties}},
    }


def link(link_id, source, sink, port=0):
    return {
        "id": link_id,
        "type": "PipeWire:Interface:Link",
        "info": {
            "output-node-id": source,
            "output-port-id": port,
            "input-node-id": sink,
        },
    }


def graph(*objects):
    return privacy.apply_updates({}, list(objects))


class PrivacyStatusTests(unittest.TestCase):
    def test_microphone_monitor_and_cava(self):
        objects = graph(
            node(1, "Audio/Source", **{"node.name": "microphone"}),
            node(2, "Audio/Sink", **{"node.name": "speakers"}),
            node(3, "Stream/Input/Audio", **{"application.name": "Recorder"}),
            node(4, "Stream/Input/Audio", **{"application.name": "Monitor"}),
            node(5, "Stream/Input/Audio", **{"application.name": "cava"}),
            link(10, 1, 3),
            link(11, 2, 4),
            link(12, 1, 5),
        )
        state = privacy.describe(objects)
        self.assertEqual(state["microphones"], ["Recorder"])
        self.assertFalse(state["micUnknown"])
        # An explicit monitor port must be excluded even on a source node.
        objects = privacy.apply_updates(
            objects,
            [
                {
                    "id": 20,
                    "type": "PipeWire:Interface:Port",
                    "info": {"props": {"port.monitor": True}},
                },
                link(11, 1, 4, 20),
            ],
        )
        self.assertEqual(privacy.describe(objects)["microphones"], ["Recorder"])

    def test_portal_video_and_camera_are_distinct(self):
        objects = graph(
            node(1, "Video/Source", **{"node.name": "xdph-streaming-123"}),
            node(
                2,
                "Video/Source",
                **{"device.api": "v4l2", "node.description": "Camera"},
            ),
            node(3, "Stream/Input/Video", **{"application.name": "Browser"}),
            node(4, "Stream/Input/Video", **{"application.name": "Video call"}),
            link(10, 1, 3),
            link(11, 2, 4),
        )
        state = privacy.describe(objects)
        self.assertEqual(state["screens"], ["Browser"])
        self.assertFalse(state["screenUnknown"])

    def test_uncertain_sources_and_restricted_portal(self):
        objects = graph(
            node(1, "Stream/Input/Audio", **{"application.name": "Unknown recorder"}),
            node(2, "Stream/Input/Video", **{"application.name": "Unknown video"}),
        )
        state = privacy.describe(objects)
        self.assertTrue(state["available"])
        self.assertTrue(state["micUnknown"])
        self.assertTrue(state["screenUnknown"])
        self.assertEqual(state["microphones"], [])
        self.assertEqual(state["screens"], [])
        # A running portal source without a public consumer is uncertain, not safe.
        state = privacy.describe(
            graph(node(9, "Video/Source", **{"node.name": "xdph-streaming-123"}))
        )
        self.assertTrue(state["screenUnknown"])
        self.assertEqual(state["screens"], [])
        state = privacy.describe(
            graph(
                node(
                    9,
                    "Video/Source",
                    state="idle",
                    **{"node.name": "xdph-streaming-123"},
                )
            )
        )
        self.assertFalse(state["screenUnknown"])

    def test_deltas_preserve_identity_and_removal_clears(self):
        objects = graph(
            node(1, "Audio/Source", **{"node.name": "microphone"}),
            node(
                2,
                "Stream/Input/Audio",
                state="idle",
                **{"application.name": "Recorder", "node.name": "capture"},
            ),
            link(3, 1, 2),
        )
        self.assertEqual(privacy.describe(objects)["microphones"], [])
        updated = privacy.apply_updates(
            objects, [{"id": 2, "info": {"state": "running"}}]
        )
        self.assertEqual(privacy.describe(updated)["microphones"], ["Recorder"])
        self.assertEqual(privacy.describe(objects)["microphones"], [])
        updated = privacy.apply_updates(
            updated, [{"id": 2, "info": {"props": {"node.name": "new-name"}}}]
        )
        self.assertEqual(privacy.describe(updated)["microphones"], ["Recorder"])
        updated = privacy.apply_updates(
            updated, [{"id": 2, "info": {"props": {"application.name": None}}}]
        )
        self.assertEqual(privacy.describe(updated)["microphones"], ["new-name"])
        updated = privacy.apply_updates(updated, [{"id": 2, "info": None}])
        self.assertEqual(privacy.describe(updated)["microphones"], [])
        self.assertFalse(privacy.describe(updated)["micUnknown"])


if __name__ == "__main__":
    unittest.main()
