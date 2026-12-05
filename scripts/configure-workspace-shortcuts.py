#!/usr/bin/env python3
"""Apply or restore the workspace shortcuts through KGlobalAccel's live D-Bus API."""

import argparse
import sys

import dbus


BUS_NAME = "org.kde.kglobalaccel"
OBJECT_PATH = "/kglobalaccel"
INTERFACE = "org.kde.KGlobalAccel"


def key(modifiers: int, qt_key: int) -> int:
    return modifiers | qt_key


META = 0x10000000
CTRL = 0x04000000
ALT = 0x08000000
KEY_TAB = 0x01000001
KEY_F1 = 0x01000030
# With the installed us/intl layout, Shift+1..7 produce these Qt key symbols.
# Keep the number-row sequence too, since KGlobalAccel can report it differently
# across Qt/KWin versions and keyboard layouts.
SHIFTED_NUMBER_SYMBOLS = {
    1: ord("!"),
    2: ord("@"),
    3: ord("#"),
    4: ord("$"),
    5: ord("%"),
    6: ord("^"),
    7: ord("&"),
}


def shortcuts_for_mode(mode: str):
    changes = []
    for number in range(1, 8):
        if mode == "apply":
            values = []
        elif number <= 4:
            values = [key(CTRL, KEY_F1 + number - 1), key(META, KEY_F1 + number - 1)]
        else:
            values = []
        changes.append(("kwin", f"Switch to Desktop {number}", values))

        custom_desktop_keys = (
            [key(META, ord("0") + number)] if mode == "apply" else []
        )
        changes.append(("kwin", f"CachyActivateOrCreateDesktop{number}", custom_desktop_keys))

        if mode == "apply":
            task_keys = [key(META | ALT, ord("0") + number)]
        else:
            task_keys = [key(META, ord("0") + number)]
        changes.append(("plasmashell", f"activate task manager entry {number}", task_keys))

        if mode == "apply":
            move_keys = [
                key(META | 0x02000000, ord("0") + number),
                key(META | 0x02000000, SHIFTED_NUMBER_SYMBOLS[number]),
                key(META, SHIFTED_NUMBER_SYMBOLS[number]),
                key(META | CTRL, ord("0") + number),
            ]
            changes.append(("kwin", f"CachyMoveAndFollowDesktop{number}", move_keys))

    if mode == "apply":
        changes.extend([
            ("kwin", "Overview", [key(META, KEY_TAB), key(META, ord("W"))]),
            ("kwin", "Walk Through Windows", [key(ALT, KEY_TAB)]),
        ])
    else:
        changes.extend([
            ("kwin", "Overview", [key(META, ord("W"))]),
            ("kwin", "Walk Through Windows", [key(ALT, KEY_TAB), key(META, KEY_TAB)]),
        ])
    return changes


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("mode", choices=("apply", "restore"))
    args = parser.parse_args()

    bus = dbus.SessionBus()
    interface = dbus.Interface(bus.get_object(BUS_NAME, OBJECT_PATH), dbus_interface=INTERFACE)
    components = {}
    for component_id, label in (("kwin", "KWin"), ("plasmashell", "plasmashell")):
        component_object = bus.get_object(BUS_NAME, f"/component/{component_id}")
        component_interface = dbus.Interface(
            component_object, dbus_interface="org.kde.kglobalaccel.Component"
        )
        components[component_id] = (label, component_interface.allShortcutInfos())
    found = {}
    for component_id, (component_label, infos) in components.items():
        for info in infos:
            found[(component_id, str(info[0]))] = (component_label, str(info[1]))

    failed = []
    for component_id, action_name, key_codes in shortcuts_for_mode(args.mode):
        metadata = found.get((component_id, action_name))
        if metadata is None:
            if component_id == "kwin" and action_name.startswith("CachyMoveAndFollowDesktop"):
                failed.append(action_name)
                continue
            print(f"Acción no registrada: {component_id}/{action_name}", file=sys.stderr)
            failed.append(action_name)
            continue
        component_label, action_label = metadata
        action_id = dbus.Array(
            [component_id, action_name, component_label, action_label], signature="s"
        )
        requested = dbus.Array(key_codes, signature="i")
        accepted = list(interface.setShortcut(action_id, requested, dbus.UInt32(4)))
        # KGlobalAccel may return a chord's alternatives in a different order.
        if sorted(int(value) for value in accepted) != sorted(key_codes):
            failed.append(action_name)
            print(
                f"KGlobalAccel no aceptó {action_name}: pidió {key_codes}, asignó {accepted}",
                file=sys.stderr,
            )

    if failed:
        print("Atajos pendientes: " + ", ".join(failed), file=sys.stderr)
        return 1
    print("Atajos de escritorios aplicados." if args.mode == "apply" else "Atajos originales restaurados.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
