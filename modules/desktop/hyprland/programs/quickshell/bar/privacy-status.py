#!/usr/bin/env python3
"""Observe PipeWire's read-only object stream and report active capture clients."""

import codecs
import json
import signal
import subprocess


def props(obj):
    return (obj.get("info") or {}).get("props") or obj.get("props") or {}


def truth(value):
    return value is True or str(value).lower() in ("true", "1", "yes")


def apply_updates(objects, batch):
    """Return the graph after a batch, retaining fields omitted by monitor deltas."""

    def merge(old, update):
        result = dict(old)
        for key, value in update.items():
            if value is None:
                result.pop(key, None)
            elif isinstance(value, dict):
                prior = result.get(key)
                result[key] = merge(prior if isinstance(prior, dict) else {}, value)
            else:
                result[key] = value
        return result

    result = dict(objects)
    for obj in batch:
        if not isinstance(obj, dict) or "id" not in obj:
            continue
        node_id = obj["id"]
        if ("info" in obj and obj["info"] is None) or (
            "props" in obj and obj["props"] is None
        ):
            result.pop(node_id, None)
        else:
            result[node_id] = merge(result.get(node_id, {}), obj)
    return result


def describe(objects):
    screens, microphones = set(), set()
    screen_unknown = False
    mic_unknown = False
    links = []
    for obj in objects.values():
        if obj.get("type", "").endswith(":Link"):
            links.append(obj.get("info") or {})
    # Restricted portal clients may not expose their input node or link. A
    # running Hyprland screencast source is not evidence that capture is safe.
    for node_id, obj in objects.items():
        p = props(obj)
        if (
            obj.get("type", "").endswith(":Node")
            and (obj.get("info") or {}).get("state") == "running"
            and str(p.get("node.name", "")).startswith("xdph-streaming-")
        ):
            consumers = [
                objects.get(link.get("input-node-id"), {})
                for link in links
                if link.get("output-node-id") == node_id
            ]
            if not any(
                str(props(consumer).get("media.class", "")).startswith(
                    "Stream/Input/Video"
                )
                and (consumer.get("info") or {}).get("state") == "running"
                for consumer in consumers
            ):
                screen_unknown = True

    for node_id, obj in objects.items():
        if not obj.get("type", "").endswith(":Node"):
            continue
        info = obj.get("info") or {}
        p = props(obj)
        media = str(p.get("media.class", ""))
        audio = media.startswith("Stream/Input/Audio")
        video = media.startswith("Stream/Input/Video")
        if not (audio or video) or info.get("state") != "running":
            continue
        client = objects.get(int(p.get("client.id", -1)), {})
        cp = props(client)
        name = str(
            p.get("application.name")
            or cp.get("application.name")
            or p.get("pipewire.access.portal.app_id")
            or cp.get("pipewire.access.portal.app_id")
            or p.get("node.name")
            or "Unknown application"
        )
        if audio and (
            truth(p.get("stream.monitor"))
            or name.lower() == "cava"
            or str(p.get("node.name", "")).lower() == "cava"
        ):
            continue
        sources = []
        for link in links:
            if link.get("input-node-id") != node_id:
                continue
            source = objects.get(link.get("output-node-id"), {})
            port = objects.get(link.get("output-port-id"), {})
            sources.append((props(source), props(port)))
        if audio:
            found = False
            uncertain = not sources
            for source, port in sources:
                source_class = str(source.get("media.class", ""))
                if (
                    truth(port.get("port.monitor"))
                    or source_class.startswith("Audio/Sink")
                    or truth(source.get("stream.monitor"))
                ):
                    continue
                if source_class.startswith("Audio/Source"):
                    found = True
                else:
                    uncertain = True
            if found:
                microphones.add(name)
            elif uncertain:
                mic_unknown = True
        else:
            found = False
            uncertain = not sources
            for source, _ in sources:
                # Portal/compositor screen streams identify their role or name;
                # hardware cameras are explicitly excluded rather than called screens.
                details = " ".join(
                    str(source.get(k, ""))
                    for k in (
                        "media.class",
                        "media.role",
                        "media.name",
                        "node.name",
                        "node.description",
                        "device.api",
                        "device.name",
                        "application.name",
                        "factory.name",
                    )
                ).lower()
                if any(
                    word in details
                    for word in ("camera", "webcam", "v4l2", "libcamera")
                ):
                    continue
                if any(
                    word in details
                    for word in (
                        "screen",
                        "screencast",
                        "screen-cast",
                        "monitor",
                        "window",
                        "xdg-desktop-portal",
                        "xdph-streaming-",
                    )
                ):
                    found = True
                else:
                    uncertain = True
            if found:
                screens.add(name)
            elif uncertain:
                screen_unknown = True
    return {
        "available": True,
        "screens": sorted(screens),
        "microphones": sorted(microphones),
        "screenUnknown": screen_unknown,
        "micUnknown": mic_unknown,
    }


def main():
    child = subprocess.Popen(
        ["pw-dump", "--monitor"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL
    )

    def stop(_signal, _frame):
        raise SystemExit(0)

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    objects = {}
    decoder = json.JSONDecoder()
    utf8 = codecs.getincrementaldecoder("utf-8")()
    pending = ""
    previous = None
    try:
        while True:
            data = child.stdout.read1(65536)
            if not data:
                break
            pending += utf8.decode(data)
            while pending.strip():
                pending = pending.lstrip()
                try:
                    batch, end = decoder.raw_decode(pending)
                except json.JSONDecodeError:
                    break
                pending = pending[end:]
                if not isinstance(batch, list):
                    continue
                objects = apply_updates(objects, batch)
                state = describe(objects)
                if state != previous:
                    print(json.dumps(state, ensure_ascii=True), flush=True)
                    previous = state
    finally:
        if child.poll() is None:
            child.terminate()
        child.wait()
        print(
            json.dumps(
                {
                    "available": False,
                    "screens": [],
                    "microphones": [],
                    "screenUnknown": False,
                    "micUnknown": False,
                }
            ),
            flush=True,
        )


if __name__ == "__main__":
    main()
