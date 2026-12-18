#!/usr/bin/env bash
set -euo pipefail

NEXA_REPO="${NEXA_REPO:-meypanhawath/nexa-cli}"
NEXA_VERSION="${NEXA_VERSION:-latest}"
NEXA_INSTALL_DIR="${NEXA_INSTALL_DIR:-$HOME/.local/share/nexa}"
NEXA_BIN_DIR="${NEXA_BIN_DIR:-$HOME/.local/bin}"
NEXA_LOCAL_DIST="${NEXA_LOCAL_DIST:-}"

log() {
  printf '  \033[1m■\033[0m %s\n' "$*"
}

warn() {
  printf '  \033[33m!\033[0m %s\n' "$*" >&2
}

fail() {
  printf '  \033[31m✕\033[0m %s\n' "$*" >&2
  exit 1
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || fail "Missing required command: $1"
}

find_uv() {
  if command -v uv >/dev/null 2>&1; then
    command -v uv
    return 0
  fi
  for candidate in "$HOME/.local/bin/uv" "$HOME/.cargo/bin/uv"; do
    if [ -x "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

verify_checksums() {
  local dir="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    (cd "$dir" && sha256sum -c SHA256SUMS.txt >/dev/null)
  elif command -v shasum >/dev/null 2>&1; then
    (cd "$dir" && shasum -a 256 -c SHA256SUMS.txt >/dev/null)
  else
    warn "Neither sha256sum nor shasum found; skipping checksum verification."
  fi
}

printf '\n'
log "Installing Nexa CLI (${NEXA_REPO} · ${NEXA_VERSION})"

if [ -z "$NEXA_LOCAL_DIST" ]; then
  need_cmd curl
fi

# 1. Ensure uv is available (skip if already installed, install automatically if missing).
if UV_BIN="$(find_uv)"; then
  log "Found uv at ${UV_BIN} (skipping uv install)"
else
  log "Installing uv (Python package & runtime manager)..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
  UV_BIN="$(find_uv)" || fail "uv installed but could not be found in PATH or ~/.local/bin."
  log "Installed uv at ${UV_BIN}"
fi

# 2. Fetch wheels + SHA256SUMS.txt from GitHub Releases (or local dist for testing).
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if [ -n "$NEXA_LOCAL_DIST" ]; then
  log "Using local release directory: ${NEXA_LOCAL_DIST}"
  cp "$NEXA_LOCAL_DIST"/SHA256SUMS.txt "$TMP_DIR/"
  cp "$NEXA_LOCAL_DIST"/*.whl "$TMP_DIR/"
else
  if [ "$NEXA_VERSION" = "latest" ]; then
    BASE_URL="https://github.com/${NEXA_REPO}/releases/latest/download"
  else
    BASE_URL="https://github.com/${NEXA_REPO}/releases/download/${NEXA_VERSION}"
  fi

  log "Downloading release manifest..."
  curl -fsSL "${BASE_URL}/SHA256SUMS.txt" -o "$TMP_DIR/SHA256SUMS.txt" \
    || fail "Could not download SHA256SUMS.txt from ${BASE_URL}"

  while read -r _hash filename; do
    [ -n "${filename:-}" ] || continue
    # Strip any leading '*' binary-mode prefix from sha256sum output.
    clean_name="${filename#\*}"
    log "Downloading ${clean_name}..."
    curl -fsSL "${BASE_URL}/${clean_name}" -o "$TMP_DIR/${clean_name}" \
      || fail "Failed to download ${clean_name}"
  done < "$TMP_DIR/SHA256SUMS.txt"
fi

log "Verifying SHA-256 checksums..."
verify_checksums "$TMP_DIR"

# 3. Create/refresh isolated Python 3.12 virtualenv under ~/.local/share/nexa/.venv.
mkdir -p "$NEXA_INSTALL_DIR/data" "$NEXA_INSTALL_DIR/storage" "$NEXA_BIN_DIR"

log "Setting up isolated Python 3.12 environment in ${NEXA_INSTALL_DIR}/.venv..."
"$UV_BIN" venv --python 3.12 --clear "$NEXA_INSTALL_DIR/.venv" >/dev/null

log "Installing Nexa packages..."
"$UV_BIN" pip install \
  --python "$NEXA_INSTALL_DIR/.venv/bin/python" \
  "$TMP_DIR"/*.whl >/dev/null

# 4. Install executable wrapper at ~/.local/bin/nexa.
cat > "$NEXA_BIN_DIR/nexa" <<EOF
#!/usr/bin/env sh
export NEXA_HOME="\${NEXA_HOME:-${NEXA_INSTALL_DIR}}"
exec "${NEXA_INSTALL_DIR}/.venv/bin/nexa" "\$@"
EOF
chmod +x "$NEXA_BIN_DIR/nexa"

INSTALLED_VER="$("$NEXA_BIN_DIR/nexa" --version 2>/dev/null || echo "nexa")"

printf '\n'
log "Installed ${INSTALLED_VER} -> ${NEXA_BIN_DIR}/nexa"
log "Workspace directory: ${NEXA_INSTALL_DIR}"

case ":${PATH}:" in
  *":${NEXA_BIN_DIR}:"*)
    printf '\n  Run \033[1mnexa\033[0m to start (first run walks you through Ollama or API key setup).\n\n'
    ;;
  *)
    printf '\n'
    warn "${NEXA_BIN_DIR} is not in your PATH yet. Add it with:"
    printf '    bash/zsh : export PATH="%s:$PATH"\n' "$NEXA_BIN_DIR"
    printf '    fish     : fish_add_path "%s"\n\n' "$NEXA_BIN_DIR"
    printf '  Then run \033[1mnexa\033[0m to start.\n\n'
    ;;
esac
