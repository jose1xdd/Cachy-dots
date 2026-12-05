# KDE Plasma development environment

Checked on CachyOS, Plasma 6.8.3, KDE on Wayland, 2026-11-24. `pacman -Si` was used to identify repository names; CachyOS package metadata and Arch `extra` use the listed package names below. Versions can move with rolling releases.

## Tool inventory

| Tool | Current result | Arch/CachyOS package | Notes |
|---|---|---|---|
| `spectacle` | Installed (`1:6.8.3-1.1`); full-screen and active-window capture work in the current full-access session | `spectacle` | Captures were inspected at 1920×1080 and for an active plasmoid window. |
| `plasmoidviewer` | Installed (`plasma-sdk`); help works and a user plasmoid launched from its package directory | `plasma-sdk` | Previewed in a temporary viewer window without adding it to the panel. |
| `plasmawindowed` | Installed (`plasma-workspace`); `--help` works | `plasma-workspace` | Limited viewer for already installed applets; not a substitute for source-directory testing. |
| `kpackagetool6` | Installed (`kpackage`); `--version` works | `kpackage` | Avoid live installs for routine previews. |
| `kwriteconfig6`, `kreadconfig6` | Installed (`kconfig`) | `kconfig` | Confirmed by `pacman -Qo`. |
| `qmllint`, `qmlformat` | Present at `/usr/lib/qt6/bin/`; version 6.12.0 works, not on current PATH | `qt6-declarative` | Invoke with full path or add Qt's bin directory to PATH for the session. |
| `qdbus` Qt 6 equivalent | `qdbus6` installed (`qt6-tools`); connects to the active session bus | `qt6-tools` | `qdbus6` is the Qt 6 command. |
| ImageMagick | Installed (`7.1.2.36-2.1`); `magick` works | `imagemagick` | Comparison script tested on a generated before/after image pair. |
| ShellCheck | Installed (`0.11.0-168`); scripts pass | `shellcheck` | Static analysis passed for packaged visual-validation scripts. |
| `git` | Installed; `git --version` works | `git` | Current version 2.56.1. |

CachyOS sync metadata reports packages from `cachyos-extra-v3` and Arch `extra`; examples checked: `spectacle`, `plasma-sdk`, `plasma-workspace`, `kpackage`, `kconfig`, `qt6-tools`, `qt6-declarative`, `imagemagick`, `shellcheck`, `git`. Exact dependency mapping for commands was confirmed locally with `pacman -Qo` where installed.

## Validation results and remaining limits

With full access, the current shell is attached to KDE Plasma 6 on Wayland and `qdbus6` can enumerate services on `/run/user/1000/bus`. Earlier restricted runs could not access the bus; after the permission change, those checks succeeded.

`qmllint --version`, `qmlformat --version`, `kpackagetool6 --version`, `kwriteconfig6 --help`, `kreadconfig6 --help`, `qdbus6 --help`, and `git --version` work. A temporary minimal QtQuick QML fixture passed `qmllint` and `qmlformat`, including through the PATH-independent helper. Linting the existing `discord-voice` QML in the separate `cachyos-dotfiles` checkout returned 0 errors and 49 warnings; no source was changed. ShellCheck passes for all packaged scripts. The image comparison script generated and visually displayed a diff from a temporary pair. A 1920×1080 desktop capture and an active-window capture of the test plasmoid were also inspected. Codex CLI 0.172.0 read all three project skills through `codex exec --sandbox read-only`; each returned its expected workflow instructions. Full-screen and active-window capture and the source-directory plasmoid preview now work. Region selection was not exercised because it requires interactive selection. No appearance settings or panel configuration were changed.

## Development packages and runtime limits

- `plasma-sdk`: provides `plasmoidviewer` for local source-package previews.
- `imagemagick`: enables optional image difference output.
- `shellcheck`: enables the requested Bash static checks.

The user authorized installation and installed these packages. `pacman -Q` confirms `plasma-sdk 6.8.3-1.1`, `imagemagick 7.1.2.36-2.1`, and `shellcheck 0.11.0-168`. An earlier restricted run could not elevate sudo or reach the session bus; the active full-access run can use the graphical session.

The reproducible developer-tool set is tracked in `packages/development.txt` and is intentionally not part of the desktop installer.

All three skills are installed both project-locally in `.agents/skills/` and globally in `/home/jose/.agents/skills/`. Codex CLI confirmed discovery and read instructions from the project checkout and from a different repository. `AGENTS.md` names the project-local skills as required for their matching task types.

## Third-party complement review

| Candidate | Utility and compatibility | Maintenance/security/permission assessment | Decision |
|---|---|---|---|
| `openai/skills` curated `screenshot` | Generic screenshot workflows; its Linux helper selects `scrot`, `gnome-screenshot`, or ImageMagick `import`, not Spectacle. App/window name targeting is macOS-only. | Source instructions reviewed. No privilege escalation is requested, but Linux dependencies are not installed here; native Wayland compatibility is not established by its Linux helper. Official repository activity is current. | Don't install for this KDE workflow; local Spectacle scripts fit better. |
| `rolandreads/claude-skill-kde-screenshot` | KDE-focused Spectacle commands cover full screen, active window and interactive region on Wayland. | `SKILL.md` instructions reviewed; no helper code or privileged operations required. Repo maintenance activity and license could not be verified from the available repository view. Claude-specific wording is easy to adapt. | Don't install; use only as a reviewed command reference. |
| `agent-sh/computer-use-linux` | Broad Linux desktop automation, including KDE/Wayland, screenshots and window targeting | Active public repository with MIT license. Requires user-session D-Bus/AT-SPI; optional `ydotoold` has `/dev/uinput` access and can synthesize arbitrary input. Remote HTTP is opt-in. Larger privilege and attack surface than screenshot-only validation. | Not needed for current scope; do not install. Consider only for an explicit desktop-control requirement after source review. |
| `upstash/context7` | Can retrieve current library/framework docs; useful for broad library work | Public MIT-licensed project, actively maintained. Local `npx` execution downloads/runs Node code; remote service may require network/API setup. KDE developer docs and Plasma source are the authoritative references for this project. | Optional, not necessary; do not install or configure. |

Reviewed primary sources: [OpenAI screenshot skill](https://github.com/openai/skills/tree/main/skills/.curated/screenshot), [KDE Wayland screenshot skill](https://github.com/rolandreads/claude-skill-kde-screenshot), [computer-use-linux security notes](https://github.com/agent-sh/computer-use-linux#security), [Context7 MCP](https://github.com/upstash/context7). The OpenAI skill's Linux fallback list is `scrot`, `gnome-screenshot`, and ImageMagick `import`; it does not use Spectacle, and its window-name targeting is macOS-only. The KDE-specific skill uses Spectacle CLI modes that suit this machine, but its Wayland window targeting still depends on focus/cursor or manual region selection; its `qdbus` example should be adapted to `qdbus6`. Its instructions are small and require no extra privileged tool. Current maintenance activity for the rolandreads repository could not be established from the available source view. No third-party source was installed or executed.

## Local scripts

- `../.agents/skills/desktop-visual-validation/scripts/capture.sh` captures before/after images in full, active-window or interactive-region mode using Spectacle.
- `../.agents/skills/desktop-visual-validation/scripts/compare.sh` writes an optional difference image when ImageMagick 7 is present. Always visually inspect the source images.
