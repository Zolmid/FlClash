#!/usr/bin/env bash
set -euo pipefail

if command -v unzip >/dev/null 2>&1; then
  exit 0
fi

shim_dir="$(mktemp -d "$(cygpath -u "$RUNNER_TEMP")/flutter-unzip.XXXXXX")"
cat > "$shim_dir/unzip" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 5 || $1 != -q || $2 != -o || $4 != -d ]]; then
  echo 'Expected unzip -q -o ARCHIVE -d DIRECTORY' >&2
  exit 2
fi

windows_dir="$(cygpath -u "${SystemRoot:-${SYSTEMROOT:-C:\Windows}}")"
exec "$windows_dir/System32/tar.exe" -xf "$3" -C "$5"
EOF
chmod +x "$shim_dir/unzip"
cygpath -w "$shim_dir" >> "$GITHUB_PATH"
