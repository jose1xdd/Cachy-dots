# Project instructions

This repository contains KDE Plasma 6 dotfiles and visual components for CachyOS. Preserve user changes and keep upstream configuration separate from project overlays.

## Required project skills

- Use `$kde-plasma-development` for Plasma, plasmoid, QML, Kirigami, panel, popup, or theme work.
- Use `$desktop-visual-validation` before and after every visual change.
- Use `$linux-dotfiles-management` for installers, Bash scripts, backups, dependencies, or configuration management.

## Required validation for visual work

- Before any visual edit, capture the affected desktop, window, panel, widget or popup with the `desktop-visual-validation` skill. Capture the same state after the edit.
- Inspect the actual before/after screenshots visually. Geometry or pixel metrics alone are not sufficient evidence.
- If the current process cannot access the graphical session, D-Bus or Spectacle, report the limitation and request a manual screenshot before claiming the visual result is validated.
- Test plasmoids from their source package with `plasmoidviewer` when available. Do not use the live panel or restart `plasmashell` as the normal development loop.
- Validate QML with `.agents/skills/kde-plasma-development/scripts/validate-qml.sh` (it finds Qt 6 `qmllint` outside `PATH`); verify API names against Plasma 6 documentation/source. Do not invent QML properties or rely on obsolete Plasma 5 APIs.
- Do not install system packages, change the active desktop, or apply a visual preset without user authorization. Make reversible changes and preserve a backup of any live config touched.
