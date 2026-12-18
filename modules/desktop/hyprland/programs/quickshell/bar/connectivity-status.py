#!/usr/bin/env python3
"""Collect local NetworkManager and BlueZ state without changing either service."""

import json
import os
import re
import subprocess
import time


def command(*argv):
    try:
        result = subprocess.run(
            argv,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
            timeout=4,
            env={**os.environ, "LC_ALL": "C", "NO_COLOR": "1", "TERM": "dumb"},
        )
    except (OSError, subprocess.TimeoutExpired):
        return None
    return result.stdout if result.returncode == 0 else None


def fields(line):
    """Split nmcli's escaped terse output, preserving colons and backslashes."""
    result, field = [], []
    escaped = False
    for char in line:
        if escaped:
            field.append(char)
            escaped = False
        elif char == "\\":
            escaped = True
        elif char == ":":
            result.append("".join(field))
            field = []
        else:
            field.append(char)
    if escaped:
        field.append("\\")
    result.append("".join(field))
    return result


def network():
    result = {
        "available": False,
        "kind": "unavailable",
        "tooltip": "NetworkManager unavailable",
    }
    output = command(
        "nmcli",
        "-w",
        "3",
        "-t",
        "-e",
        "yes",
        "-f",
        "GENERAL.DEVICE,GENERAL.TYPE,GENERAL.STATE,IP4.ADDRESS,IP6.ADDRESS",
        "device",
        "show",
    )
    if output is None:
        return result
    devices, current = [], None
    for line in output.splitlines():
        parts = fields(line)
        if len(parts) < 2:
            continue
        key, value = parts[0], ":".join(parts[1:])
        if key == "GENERAL.DEVICE":
            current = {"name": value, "type": "", "state": "", "addresses": []}
            devices.append(current)
        elif current is not None:
            if key == "GENERAL.TYPE":
                current["type"] = value
            elif key == "GENERAL.STATE":
                current["state"] = value
            elif key.startswith(("IP4.ADDRESS[", "IP6.ADDRESS[")):
                current["addresses"].append(value)
    devices = [d for d in devices if d["type"] in ("wifi", "ethernet")]
    connected = [d for d in devices if d["state"].split(" ", 1)[0] == "100"]
    ssids = {}
    wifi_output = None
    if any(d["type"] == "wifi" for d in connected):
        wifi_output = command(
            "nmcli",
            "-w",
            "3",
            "-t",
            "-e",
            "yes",
            "-f",
            "IN-USE,SSID,DEVICE,SIGNAL",
            "device",
            "wifi",
            "list",
            "--rescan",
            "no",
        )
        if wifi_output is not None:
            for line in wifi_output.splitlines():
                parts = fields(line)
                if len(parts) == 4 and parts[0] == "*":
                    ssids[parts[2]] = (
                        parts[1],
                        int(parts[3]) if parts[3].isdigit() else None,
                    )
    lines = []
    for device in devices:
        kind = "Wi-Fi" if device["type"] == "wifi" else "Ethernet"
        lines.append(f"{kind}: {device['name']} ({device['state'] or 'unknown'})")
        if device in connected and device["type"] == "wifi":
            access_point = ssids.get(device["name"])
            lines.append(
                "  ESSID: "
                + (
                    access_point[0]
                    if access_point and access_point[0]
                    else "unavailable"
                )
            )
        lines.extend("  Address: " + address for address in device["addresses"])
    if not lines:
        lines.append("No Wi-Fi or Ethernet interfaces")
    counters = []
    for device in connected:
        name = device["name"]
        if "/" in name or name in (".", ".."):
            continue
        try:
            with open(
                f"/sys/class/net/{name}/statistics/rx_bytes", encoding="ascii"
            ) as rx:
                received = int(rx.read())
            with open(
                f"/sys/class/net/{name}/statistics/tx_bytes", encoding="ascii"
            ) as tx:
                sent = int(tx.read())
            counters.append({"name": name, "rx": received, "tx": sent})
        except (OSError, ValueError):
            pass
    signal = next(
        (
            ssids[d["name"]][1]
            for d in connected
            if d["type"] == "wifi" and d["name"] in ssids
        ),
        None,
    )
    result.update(
        available=True,
        kind=(connected[0]["type"] if connected else "disconnected"),
        tooltip="\n".join(lines),
        signal=signal,
        counters=counters,
        sampledAt=time.monotonic(),
    )
    return result


def bluetooth():
    result = {
        "available": False,
        "powered": False,
        "connected": 0,
        "tooltip": "Bluetooth unavailable",
    }
    show = command("bluetoothctl", "show")
    if show is None:
        return result
    match = re.search(r"^\s*Powered:\s*(yes|no)\s*$", show, re.MULTILINE)
    if not match:
        return result
    if match.group(1) == "no":
        result.update(available=True, tooltip="Bluetooth powered off")
        return result
    result.update(
        available=True,
        powered=True,
        tooltip="Bluetooth on; connected devices unavailable",
    )
    output = command("bluetoothctl", "devices", "Connected")
    if output is None:
        return result
    aliases = []
    for line in output.splitlines():
        match = re.match(r"^Device\s+([0-9A-Fa-f:]{17})(?:\s+(.*))?$", line.strip())
        if match:
            aliases.append(match.group(2) or match.group(1))
    result.update(
        connected=len(aliases),
        tooltip=(
            "Bluetooth connected:\n" + "\n".join(aliases)
            if aliases
            else "Bluetooth on; no connected devices"
        ),
    )
    return result


print(json.dumps({"network": network(), "bluetooth": bluetooth()}, ensure_ascii=False))
