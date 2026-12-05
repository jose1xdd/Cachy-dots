#!/usr/bin/python3
"""Two-press Meta sequence for the existing Plasma dock.

All subprocess output is retained in the user journal so failures in the
PlasmaShell script or KGlobalAccel hand-off are visible instead of looking
like a successful transition.
"""
import logging
import subprocess

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib


SERVICE = "org.cachy.dots.AppGridSequence"
OBJECT_PATH = "/org/cachy/dots/AppGridSequence"
ACCEL_COMPONENT = "cachy_dots_appgrid_sequence"
ACCEL_ACTION = "MetaSequence"
ACTION = [ACCEL_COMPONENT, ACCEL_ACTION, "Cachy-dots", "Meta dock / AppGrid sequence"]
KWIN_ACTION = ["kwin", "Cachy-dots AppGrid sequence", "", ""]
META_KEY = "[([16777250],)]"
NO_KEYS = "[]"
PANEL_ID = 728

# Move the existing dock out of Plasma's floating inset while it is shown.
# Setting hiding to none first can expose an intermediate floating gap.
SHOW_DOCK_SCRIPT = f"""
var ps=panels(), dock=null;
for (var i=0; i<ps.length; ++i) if (ps[i].id === {PANEL_ID}) dock=ps[i];
if (!dock) throw new Error("dock panel {PANEL_ID} not found");
dock.floating=false;
dock.hiding="none";
var appgrid=dock.widgets("dev.xarbit.appgrid.panel");
if (appgrid.length !== 1) throw new Error("expected one AppGrid, found "+appgrid.length);
appgrid[0].globalShortcut="Meta";
print("APPGRID_SEQUENCE_STATE="+JSON.stringify({{
    id:dock.id, hiding:dock.hiding, floating:dock.floating,
    appgrid:appgrid.length, tasks:dock.widgets("org.kde.plasma.icontasks").length,
    shortcut:appgrid[0].globalShortcut
}}));
"""

HIDE_DOCK_SCRIPT = f"""
var ps=panels(), dock=null;
for (var i=0; i<ps.length; ++i) if (ps[i].id === {PANEL_ID}) dock=ps[i];
if (!dock) throw new Error("dock panel {PANEL_ID} not found");
var appgrid=dock.widgets("dev.xarbit.appgrid.panel");
if (appgrid.length !== 1) throw new Error("expected one AppGrid, found "+appgrid.length);
appgrid[0].globalShortcut="";
appgrid[0].currentConfigGroup=["Shortcuts"];
appgrid[0].writeConfig("global","");
dock.hiding="autohide";
dock.floating=true;
print("APPGRID_SEQUENCE_STATE="+JSON.stringify({{
    id:dock.id, hiding:dock.hiding, floating:dock.floating,
    appgrid:appgrid.length, tasks:dock.widgets("org.kde.plasma.icontasks").length,
    shortcut:appgrid[0].globalShortcut
}}));
"""


logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s",
)
log = logging.getLogger("appgrid-sequence")


def command(label, *args):
    """Run and journal both stdout and stderr; raise on any failed phase."""
    result = subprocess.run(args, check=False, capture_output=True, text=True)
    stdout, stderr = result.stdout.strip(), result.stderr.strip()
    log.info("%s command=%r rc=%d stdout=%r stderr=%r",
             label, args, result.returncode, stdout, stderr)
    if result.returncode:
        raise RuntimeError(f"{label} failed with exit status {result.returncode}")
    return stdout


def plasma_script(label, script, expected):
    result = command(
        label,
        "qdbus6", "org.kde.plasmashell", "/PlasmaShell",
        "org.kde.PlasmaShell.evaluateScript", script,
    )
    marker = "APPGRID_SEQUENCE_STATE="
    state = next((line.split(marker, 1)[1] for line in result.splitlines()
                  if marker in line), None)
    if state is None:
        raise RuntimeError(f"{label}: evaluateScript returned no state marker: {result!r}")
    if expected not in state:
        raise RuntimeError(f"{label}: unexpected panel state: {state}")
    log.info("%s verified panel state=%s", label, state)
    return state


def accel_keys(label, action, keys):
    command(
        label,
        "gdbus", "call", "--session",
        "--dest", "org.kde.kglobalaccel", "--object-path", "/kglobalaccel",
        "--method", "org.kde.KGlobalAccel.setShortcutKeys",
        str(action), keys, "2",  # SetPresent: this process owns the action.
    )


class AppGridSequence(dbus.service.Object):
    def __init__(self, bus):
        super().__init__(bus, OBJECT_PATH)
        self.timeout_id = 0
        self.phase = "recovering"
        self.accel_path = None
        # Receive modifier-only events directly from KGlobalAccel. KWin's
        # registerShortcut(Meta) action was present in the registry but its
        # callback never ran for the physical key in this Wayland session.
        bus.add_signal_receiver(
            self.on_global_shortcut_pressed,
            signal_name="globalShortcutPressed",
            dbus_interface="org.kde.kglobalaccel.Component",
            bus_name="org.kde.kglobalaccel",
            path="/component/" + ACCEL_COMPONENT,
            arg0=ACCEL_COMPONENT,
            arg1=ACCEL_ACTION,
        )
        GLib.timeout_add(1000, self.recover_dock)

    def setup_accelerator(self):
        action_id = str(ACTION)
        command(
            "kglobalaccel-register-action",
            "gdbus", "call", "--session",
            "--dest", "org.kde.kglobalaccel", "--object-path", "/kglobalaccel",
            "--method", "org.kde.KGlobalAccel.doRegister", action_id,
        )
        # Remove the old KWin script binding and unload this one script once;
        # never toggle KWin's plugin during a key cycle.
        command(
            "kglobalaccel-remove-old-kwin-binding",
            "gdbus", "call", "--session",
            "--dest", "org.kde.kglobalaccel", "--object-path", "/kglobalaccel",
            "--method", "org.kde.KGlobalAccel.setForeignShortcutKeys",
            str(KWIN_ACTION), NO_KEYS,
        )
        loaded = command(
            "kwin-script-loaded-check", "qdbus6", "org.kde.KWin",
            "/Scripting", "org.kde.kwin.Scripting.isScriptLoaded",
            "cachy-dots-appgrid-sequence",
        )
        if loaded.strip().lower() == "true":
            command(
                "kwin-unload-obsolete-shortcut-script", "qdbus6",
                "org.kde.KWin", "/Scripting",
                "org.kde.kwin.Scripting.unloadScript",
                "cachy-dots-appgrid-sequence",
            )
            log.info("phase=obsolete-kwin-binding-unloaded once=true")
        # getComponent() is an in-process C++ API and the legacy D-Bus
        # adaptor returns an empty string on Plasma 6. doRegister() exposes
        # the component at this deterministic object path.
        self.accel_path = "/component/" + ACCEL_COMPONENT
        accel_keys("kglobalaccel-meta-register", ACTION, META_KEY)
        active = command(
            "kglobalaccel-component-active-check", "qdbus6",
            "org.kde.kglobalaccel", self.accel_path,
            "org.kde.kglobalaccel.Component.isActive",
        )
        if active.strip().lower() != "true":
            raise RuntimeError(f"KGlobalAccel action did not become active: {active!r}")
        log.info(
            "phase=kglobalaccel-component-ready path=%s action=%s active=%s",
            self.accel_path, ACTION, active.strip(),
        )

    def on_global_shortcut_pressed(self, component, shortcut, timestamp):
        log.info(
            "phase=physical_meta_received source=kglobalaccel component=%s "
            "action=%s timestamp=%s",
            component, shortcut, timestamp,
        )
        if component == ACCEL_COMPONENT and shortcut == ACCEL_ACTION:
            self.handle_meta()

    def recover_dock(self):
        log.warning("phase=recovery_start; restoring autohide after service start")
        try:
            self.setup_accelerator()
            self.finish_cycle("startup-recovery")
        except Exception:
            log.exception("phase=recovery_failed")
        return GLib.SOURCE_REMOVE

    @dbus.service.method(SERVICE, in_signature="", out_signature="")
    def ShowDock(self):
        # Kept for compatibility with an already-running KWin script. New
        # physical events arrive through on_global_shortcut_pressed().
        log.warning("phase=legacy_kwin_dbus_callback; prior_phase=%s", self.phase)
        self.handle_meta()

    def handle_meta(self):
        try:
            if self.phase == "waiting-second-meta":
                log.error(
                    "phase=second_meta_received_by_service; expected AppGrid "
                    "to own Meta during handoff"
                )
                # The handoff did not take; do not leave the dock stranded.
                if self.timeout_id:
                    GLib.source_remove(self.timeout_id)
                    self.timeout_id = 0
                self.finish_cycle("second-meta-service-fallback")
                return

            self.phase = "first-meta"
            log.info("phase=kglobalaccel-release-service-meta")
            accel_keys("kglobalaccel-release-service-meta", ACTION, NO_KEYS)
            log.info("phase=appgrid-meta-transfer_start")
            plasma_script("dock-show", SHOW_DOCK_SCRIPT, '"hiding":"none"')
            log.info(
                "phase=dock-logically-visible; hiding=none floating=false; "
                "visual visibility depends on Plasma animation/pointer/popup"
            )
            self.phase = "waiting-second-meta"
            # Plasma's applet action emits Plasma::Applet::activated, which is
            # the supported native activation route for AppGrid Panel.
            plasma_script("appgrid-shortcut-register", SHOW_DOCK_SCRIPT, '"shortcut":"Meta"')
            self.timeout_id = GLib.timeout_add_seconds(5, self.hide_dock)
            log.info("phase=second-meta-window-started duration_seconds=5")
        except Exception:
            log.exception("phase=first-meta-failed; attempting safe recovery")
            try:
                self.finish_cycle("failure-recovery")
            except Exception:
                log.exception("phase=failure-recovery-failed")

    def finish_cycle(self, reason):
        self.phase = "restoring"
        log.info("phase=timer_or_recovery reason=%s", reason)
        # Restore dock first. A failure must be visible and must not be
        # represented as a successful re-arm.
        plasma_script("dock-autohide", HIDE_DOCK_SCRIPT, '"hiding":"autohide"')
        log.info("phase=dock-autohide-restored")
        plasma_script("appgrid-shortcut-clear", HIDE_DOCK_SCRIPT, '"shortcut":""')
        accel_keys("kglobalaccel-meta-reregister", ACTION, META_KEY)
        log.info("phase=kglobalaccel-meta-reregistered component=%s", ACCEL_COMPONENT)
        check = command(
            "kglobalaccel-meta-registration-verify",
            "gdbus", "call", "--session",
            "--dest", "org.kde.kglobalaccel", "--object-path", "/kglobalaccel",
            "--method", "org.kde.KGlobalAccel.getGlobalShortcutsByKey",
            "16777250",
        )
        if ACCEL_ACTION not in check or ACCEL_COMPONENT not in check:
            raise RuntimeError(f"Meta is not assigned to the service action: {check}")
        log.info("phase=final_state reason=%s; service_armed=true; shortcuts=%s", reason, check)
        log.info("phase=final_state reason=%s; armed=true", reason)
        self.phase = "armed"

    def hide_dock(self):
        self.timeout_id = 0
        try:
            self.finish_cycle("five-second-timeout")
        except Exception:
            log.exception("phase=timeout-recovery-failed")
        return GLib.SOURCE_REMOVE


DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
name = dbus.service.BusName(SERVICE, bus)
app = AppGridSequence(bus)
log.info("service_started panel_id=%d", PANEL_ID)
GLib.MainLoop().run()
