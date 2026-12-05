# Cachy Glass System Tray

This is a local visual fork of KDE Plasma Workspace's native System Tray
applet. The C++ implementation and all tray interaction code are retained;
only its QML presentation is adapted.

- Upstream: https://invent.kde.org/plasma/plasma-workspace
- Branch: `Plasma/6.8`
- Source commit: `f3a15e36bde9b63137c9da442c5e7bb21d3cbeb1`
- Target runtime: Plasma 6.8.3, Qt 6.12, KDE Frameworks 6.32
- C++ source license: GPL-2.0-or-later (SPDX headers retained)
- QML source license: LGPL-2.0-or-later (SPDX headers retained)

Rebuild after a Plasma Workspace upgrade and review the upstream QML/C++ diff
before replacing the local plugin. The source is compiled into a user-local
plugin; no files under `/usr` are patched.
