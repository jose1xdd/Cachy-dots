#!/usr/bin/env bash
set -euo pipefail

env_dir="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-workspace/env"
env_file="$env_dir/cachy-dots-panel-colorizer.sh"
mkdir -p "$env_dir"
cat > "$env_file" <<'EOF'
#!/bin/sh
_cachy_qml_path="$HOME/.local/lib/qml"
case ":${QML_IMPORT_PATH:-}:" in
    *":$_cachy_qml_path:"*) ;;
    *) export QML_IMPORT_PATH="$_cachy_qml_path${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}" ;;
esac
unset _cachy_qml_path
EOF
chmod 0644 "$env_file"
printf 'Configurado QML_IMPORT_PATH para Panel Colorizer: %s\n' "$env_file"
