---
name: linux-dotfiles-management
description: Safely maintain reproducible Linux and KDE Plasma dotfiles with backups, reversible changes, idempotent Bash scripts, dependency checks, ShellCheck and Git. Use when changing installers, system configuration, package declarations or rollback workflows.
---

# Linux dotfiles management

## Safe change workflow

1. Identify the target repository and inspect `git status` first. Preserve unrelated staged and unstaged work. Keep original/upstream configuration distinct from custom overlays and scripts.
2. Before changing live KDE configuration, make a timestamped backup that preserves permissions and explain the restore path. Prefer editing versioned source and applying it through a reversible script.
3. Make scripts idempotent: repeated runs should converge without duplicating entries or damaging user state. Quote paths, use `set -euo pipefail` where appropriate, check commands and inputs, and avoid broad `rm`, implicit `sudo`, and hard-coded device/session assumptions.
4. Prefer per-user installs under XDG user directories. Ask before package installation or commands requiring privileges. Document package names from actual CachyOS/Arch repository metadata; do not guess names.
5. Validate changed shell scripts with `bash -n` and ShellCheck when available. If ShellCheck is missing, report that fact; do not silently skip or claim it passed.
6. Review the diff and verify the restore path. Never overwrite user edits or reset a repository to make it clean. Commit only when explicitly requested.
7. For visual KDE changes, follow `desktop-visual-validation`: before/after screenshots, real visual inspection, and manual screenshots if the session cannot be captured.

## Configuration rules

- Use `kwriteconfig6`/`kreadconfig6` only with verified group/key names and the correct config file; record old values before changing live settings.
- Keep backups private and outside generated build artifacts. Restore only state changed by the operation.
- Check that installed Plasma/Qt versions support an API or setting and account for rolling-release updates.
- Record dependencies, optional tools and their purpose in project documentation.
