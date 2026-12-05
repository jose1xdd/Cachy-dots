---
name: desktop-visual-validation
description: Capture and inspect KDE Plasma 6 desktop, window, region, panel, plasmoid and popup changes on Wayland using Spectacle. Use before and after visual changes or when producing screenshot evidence.
---

# Desktop visual validation

Use the scripts in this skill's `scripts/` directory. By default they save evidence under `Cachy-dots/visual-evidence/`; pass another directory to keep evidence elsewhere. Use matching capture modes and framing before and after a change.

## Capture flow

1. Capture a `before` image before changing appearance. Keep display scale, panel state, window size, cursor policy and UI state the same for the corresponding `after` image.
2. Use full-screen mode for desktop/panel changes, active-window mode for a focused widget, and region mode to select a popup or detail interactively. Region selection may require user interaction.
3. After the change, create an `after` capture. Use `compare.sh` for an optional aligned difference image and numeric metric.
4. Open and inspect the original before/after images and, if useful, the diff. Judge geometry, color, padding, transparency, corner radius, alignment, clipping and popup placement. Pixel comparison is supporting evidence only.
5. If the graphical session, D-Bus, portal or Spectacle is unavailable, report the failure and ask for a manual screenshot. Do not infer appearance from source code or a successful command.
6. Record commands, image paths, display/session conditions and observations. Keep screenshots free of unrelated private content; store evidence only where expected.

Usage:

```sh
scripts/capture.sh before panel full
scripts/capture.sh after panel full
scripts/capture.sh before popup region
scripts/capture.sh after popup region
scripts/compare.sh visual-evidence/before-panel.png visual-evidence/after-panel.png
```

The capture script accepts `before|after LABEL [full|active|region] [OUTPUT_DIR]`. Region capture is interactive. It uses Spectacle's CLI and does not change Plasma settings. `compare.sh` requires ImageMagick 7 (`magick`); it reports a clear error if unavailable.

For a plasmoid, validate QML, then run it directly from its package directory with `plasmoidviewer` in the desired form factor/location. Capture its window and popup states. Do not add it to the live panel just to take a screenshot. If no usable session is attached, request a manual screenshot from the user.
