#!/usr/bin/env python3
"""Stream local hardware status without requiring a system service."""

import json
import sys
import time
from pathlib import Path


def read(path):
    try:
        return path.read_text().strip()
    except OSError:
        return None


def number(path):
    try:
        return int(read(path))
    except (TypeError, ValueError):
        return None


def cpu_times():
    result = {}
    for line in Path("/proc/stat").read_text().splitlines():
        parts = line.split()
        if not parts or not (
            parts[0] == "cpu" or parts[0].startswith("cpu") and parts[0][3:].isdigit()
        ):
            continue
        values = [int(v) for v in parts[1:9]]
        result[parts[0]] = (
            sum(values),
            values[3] + (values[4] if len(values) > 4 else 0),
        )
    return result


def cpu_usage(previous, current):
    def usage(name):
        if name not in previous or name not in current:
            return None
        total = current[name][0] - previous[name][0]
        idle = current[name][1] - previous[name][1]
        return (
            max(0, min(100, round(100 * (total - idle) / total))) if total > 0 else None
        )

    cores = sorted(
        (name for name in current if name != "cpu"), key=lambda name: int(name[3:])
    )[:4]
    return {"usage": usage("cpu"), "cores": [usage(name) for name in cores]}


def memory():
    data = {}
    for line in Path("/proc/meminfo").read_text().splitlines():
        key, _, value = line.partition(":")
        if value.strip():
            data[key] = int(value.split()[0])
    total = data["MemTotal"]
    used = total - data.get("MemAvailable", data.get("MemFree", 0))
    return {
        "percent": round(100 * used / total),
        "used": used / 1048576,
        "total": total / 1048576,
    }


def brightness():
    for device in sorted(Path("/sys/class/backlight").glob("*")):
        value, maximum = (
            number(device / "brightness"),
            number(device / "max_brightness"),
        )
        if value is not None and maximum and maximum > 0:
            return {"percent": round(100 * value / maximum), "device": device.name}
    return None


def battery():
    supplies = list(Path("/sys/class/power_supply").glob("*"))
    batteries = sorted(
        p
        for p in supplies
        if read(p / "type") == "Battery" and number(p / "present") != 0
    )
    if not batteries:
        return None
    online = any(
        number(p / "online") == 1 for p in supplies if read(p / "type") != "Battery"
    )
    entries = []
    for device in batteries:
        state = read(device / "status") or "Unknown"
        energy = (
            number(device / "energy_now"),
            number(device / "energy_full"),
            number(device / "power_now"),
        )
        charge = (
            number(device / "charge_now"),
            number(device / "charge_full"),
            number(device / "current_now"),
        )
        entries.append(
            {
                "name": device.name,
                "capacity": number(device / "capacity"),
                "state": state,
                "energy": energy,
                "charge": charge,
                "voltage": number(device / "voltage_min_design"),
            }
        )
    # Never combine charge and energy units, or average percentages from
    # differently sized batteries. A partial aggregate would be misleading.
    units = next(
        (
            unit
            for unit in ("energy", "charge")
            if all(
                e[unit][0] is not None and e[unit][1] is not None and e[unit][1] > 0
                for e in entries
            )
        ),
        None,
    )
    if units == "charge" and len(entries) > 1:
        voltages = {e["voltage"] for e in entries}
        if None in voltages or len(voltages) != 1:
            units = None
    if units:
        now = sum(e[units][0] for e in entries)
        full = sum(e[units][1] for e in entries)
        capacity = max(0, min(100, round(100 * now / full)))
    elif len(entries) == 1 and entries[0]["capacity"] is not None:
        capacity = max(0, min(100, entries[0]["capacity"]))
    else:
        capacity = None
    states = {e["state"] for e in entries}
    if "Charging" in states and "Discharging" in states:
        state = "Mixed"
    elif "Charging" in states:
        state = "Charging"
    elif "Discharging" in states:
        state = "Discharging"
    elif online:
        state = "Plugged in"
    elif states == {"Full"}:
        state = "Full"
    else:
        state = "Unknown"
    seconds = None
    # A combined estimate is meaningful only when every battery contributes
    # a positive rate and all are in the same active state.
    if units and states == {state} and state in ("Charging", "Discharging"):
        rates = [e[units][2] for e in entries]
        if all(rate is not None and rate > 0 for rate in rates):
            seconds = max(
                0, (full - now if state == "Charging" else now) * 3600 / sum(rates)
            )
    return {
        "capacity": capacity,
        "state": state,
        "seconds": seconds,
        "devices": ", ".join(e["name"] for e in entries),
    }


def main():
    previous = {}
    data = {"cpu": None, "memory": None, "brightness": None, "battery": None}
    next_cpu = next_memory = 0
    errors = {}
    while True:
        now = time.monotonic()
        if now >= next_cpu:
            try:
                current = cpu_times()
                data["cpu"] = cpu_usage(previous, current)
                previous = current
                errors.pop("CPU", None)
            except (OSError, ValueError, IndexError) as error:
                data["cpu"] = None
                previous = {}
                errors["CPU"] = str(error)
            next_cpu = now + 10
        if now >= next_memory:
            try:
                data["memory"] = memory()
                errors.pop("Memory", None)
            except (OSError, ValueError, KeyError, ZeroDivisionError) as error:
                data["memory"] = None
                errors["Memory"] = str(error)
            next_memory = now + 30
        for name, sample in (("brightness", brightness), ("battery", battery)):
            try:
                data[name] = sample()
                errors.pop(name.capitalize(), None)
            except (OSError, ValueError) as error:
                data[name] = None
                errors[name.capitalize()] = str(error)
        data["error"] = "; ".join(key + ": " + value for key, value in errors.items())
        print(json.dumps(data, separators=(",", ":")), flush=True)
        time.sleep(2)


if __name__ == "__main__":
    try:
        main()
    except BrokenPipeError:
        sys.exit(0)
