import contextlib
import fcntl
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys

ACTIONS = ("status", "on", "off", "toggle", "sync")
COMMAND_TIMEOUT = 30
EFFECTS = (
    "hl.config({ animations = { enabled = false }, "
    "decoration = { blur = { enabled = false }, shadow = { enabled = false } } })"
)


def warn(message):
    print(f"power-saver: {message}", file=sys.stderr)


def settings(config):
    section = config.get("powerSaver")
    section = section if isinstance(section, dict) else {}
    result = {key: section.get(key) is not False for key in ("autoOnBattery", "reduceEffects")}
    for key in ("onEnable", "onDisable"):
        commands = section.get(key, [])
        if not isinstance(commands, list) or any(not isinstance(command, str) for command in commands):
            warn(f"powerSaver.{key} must be a list of command strings; ignoring it")
            commands = []
        result[key] = [command for command in commands if command.strip()]
    return result


def read_text(path):
    try:
        return path.read_text(encoding="utf-8").strip()
    except OSError:
        return ""


def power_source():
    supplies = Path(os.environ.get("HYPRISM_POWER_SUPPLY_DIR", "/sys/class/power_supply"))
    statuses = []
    mains_online = False
    for supply in supplies.glob("*"):
        kind = read_text(supply / "type")
        if kind == "Battery" and read_text(supply / "scope") != "Device":
            statuses.append(read_text(supply / "status"))
        elif kind == "Mains" and read_text(supply / "online") == "1":
            mains_online = True
    if not statuses:
        return None
    if mains_online or any(status in ("Charging", "Full") for status in statuses):
        return "ac"
    return "battery"


def state_directory(appearance):
    return appearance.cache_dir() / "state"


def read_state(appearance):
    try:
        value = json.loads((state_directory(appearance) / "power-saver.json").read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        value = {}
    value = value if isinstance(value, dict) else {}
    return {
        "active": value.get("active") is True,
        "reduceEffects": value.get("reduceEffects") is not False,
        "previousProfile": value.get("previousProfile") or "",
        "lastSource": value.get("lastSource"),
    }


def write_state(appearance, state):
    appearance.write_atomic(state_directory(appearance) / "power-saver.json", json.dumps(state) + "\n")


@contextlib.contextmanager
def locked(appearance):
    directory = state_directory(appearance)
    directory.mkdir(parents=True, exist_ok=True)
    with (directory / "power-saver.lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def power_profile(*arguments):
    executable = shutil.which("powerprofilesctl")
    if not executable:
        return ""
    try:
        result = subprocess.run([executable, *arguments], capture_output=True, text=True, timeout=5, check=False)
    except (OSError, subprocess.SubprocessError) as error:
        warn(str(error))
        return ""
    if result.returncode:
        warn(result.stderr.strip() or "powerprofilesctl failed")
        return ""
    return result.stdout.strip()


def compositor(action):
    if not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        return
    try:
        action()
    except (SystemExit, OSError) as error:
        warn(str(error))


def apply_effects(appearance, enabled):
    target = appearance.power_path()
    if enabled:
        appearance.write_atomic(target, EFFECTS + "\n")
        compositor(lambda: appearance.evaluate(EFFECTS, "Hyprland power saver update failed"))
    elif target.is_file():
        target.unlink()
        compositor(lambda: subprocess.run(["hyprctl", "reload"], capture_output=True, check=False))


def run_commands(appearance, commands):
    log_path = state_directory(appearance) / "power-saver.log"
    with log_path.open("w", encoding="utf-8") as log:
        for command in commands:
            print(f"$ {command}", file=log, flush=True)
            try:
                process = subprocess.Popen(["sh", "-c", command], stdin=subprocess.DEVNULL, stdout=log, stderr=log, start_new_session=True)
                try:
                    status = process.wait(timeout=COMMAND_TIMEOUT)
                except subprocess.TimeoutExpired:
                    os.killpg(process.pid, signal.SIGKILL)
                    process.wait()
                    status = "timeout"
            except OSError as error:
                status = str(error)
            if status != 0:
                print(f"[failed: {status}]", file=log, flush=True)
                warn(f"command failed ({status}): {command}; see {log_path}")


def switch(appearance, state, options, active):
    changed = state["active"] != active
    if changed and active:
        state["previousProfile"] = power_profile("get")
        power_profile("set", "power-saver")
    elif changed:
        previous = state["previousProfile"]
        power_profile("set", previous if previous and previous != "power-saver" else "balanced")
    state["active"] = active
    state["reduceEffects"] = options["reduceEffects"]
    write_state(appearance, state)
    apply_effects(appearance, active and options["reduceEffects"])
    if changed:
        run_commands(appearance, options["onEnable" if active else "onDisable"])


def run(action, config, appearance):
    if action == "status":
        return "on" if read_state(appearance)["active"] else "off"
    options = settings(config)
    with locked(appearance):
        state = read_state(appearance)
        source = power_source()
        target = state["active"]
        if action == "on":
            target = True
        elif action == "off":
            target = False
        elif action == "toggle":
            target = not state["active"]
        elif options["autoOnBattery"] and source and source != state["lastSource"]:
            target = source == "battery"
        state["lastSource"] = source
        switch(appearance, state, options, target)
        return "on" if state["active"] else "off"
