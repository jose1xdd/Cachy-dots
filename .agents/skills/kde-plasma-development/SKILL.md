---
name: kde-plasma-development
description: Develop and review KDE Plasma 6 desktop components, plasmoids, Plasma Styles, System Tray integrations, Control Center modules, Qt 6/QML and Kirigami in this CachyOS Wayland dotfiles project. Use when editing or diagnosing Plasma interfaces, popups, panel widgets, transparency, blur, anchoring, or Plasma APIs.
---

# KDE Plasma development

Target KDE Plasma 6, Qt 6, QML and Kirigami on CachyOS/Arch, Wayland and native KWin. Check the installed Plasma/Qt versions and project conventions before choosing APIs.

## Workflow

1. Read package metadata, QML, and existing configuration before editing. Distinguish upstream Plasma files from repository overlays and custom components.
2. For Plasma APIs and properties, consult the Plasma Widget documentation and current `plasma-workspace` source. Search for the exact symbol/property and verify availability in the installed version. Check Panel Colorizer's own source/docs for integration points. Never infer a QML property from its name.
3. Use Plasma 6 entry points and metadata. Do not copy Plasma 5-only APIs, imports, `metadata.desktop` patterns, or old examples without verifying their current Plasma 6 equivalent.
4. Prefer Kirigami/Plasma components and theme-aware colors/metrics. Respect form factor, location, constraints, and compact/full representations.
5. Treat popup placement, panel edge anchoring, System Tray containment, blur/translucency and input regions as compositor/platform behavior. Verify on Wayland/KWin; do not assume X11 positioning rules apply.
6. Run `scripts/validate-qml.sh` on changed QML; it locates Qt 6 `qmllint` even when `/usr/lib/qt6/bin` is not on `PATH`. If formatting is needed, resolve `qmlformat` with `command -v qmlformat` or use `/usr/lib/qt6/bin/qmlformat`; only add `--inplace` when the file should be modified. Test a widget from its source package directory with `plasmoidviewer -a /path/to/package`; choose form factor/location to match the target. `plasmawindowed` is limited and intended for already installed widgets.
7. Capture before/after evidence with `desktop-visual-validation`, inspect images visually, and record unverified behavior. Lint output or pixel metrics alone do not prove correctness.
8. Do not install a widget into the active desktop, restart `plasmashell`, or change live panel settings as a routine test. Keep test data outside live configuration; clean only paths created by the test.

## Primary references

- [Plasma Widget tutorial](https://develop.kde.org/docs/plasma/widget/)
- [KDE Developer documentation](https://develop.kde.org/docs/)
- [Plasma Workspace source](https://invent.kde.org/plasma/plasma-workspace)
- [Plasma Panel Colorizer](https://github.com/luisbocanegra/plasma-panel-colorizer)
- [Widget testing](https://develop.kde.org/docs/plasma/widget/testing/)
- [Plasma QML API](https://develop.kde.org/docs/plasma/widget/plasma-qml-api/)
