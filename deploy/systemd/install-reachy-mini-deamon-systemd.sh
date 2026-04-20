#!/usr/bin/env bash
set -Eeuo pipefail

SERVICE_NAME="reachy-mini-deamon"
PACKAGE_SPEC="reachy-mini-deamon"
EXECUTABLE_NAME="reachy-mini-deamon"
RUN_USER="${SUDO_USER:-$(id -un)}"
START_SERVICE=1

usage() {
  cat <<'USAGE'
Usage:
  ./install-reachy-mini-deamon-systemd.sh [options]

Options:
  --package SPEC      pipx package spec to install. Default: reachy-mini-deamon
  --executable NAME   executable installed by pipx. Default: reachy-mini-deamon
  --service NAME      systemd service name. Default: reachy-mini-deamon
  --user USER         Linux user that runs the daemon. Default: sudo user/current user
  --no-start          write and enable the unit, but do not start/restart it
  -h, --help          show this help

Examples:
  ./install-reachy-mini-deamon-systemd.sh
  ./install-reachy-mini-deamon-systemd.sh --package /home/radxa/reachy-mini-deamon
  ./install-reachy-mini-deamon-systemd.sh --package 'git+https://example.com/reachy-mini-deamon.git'
USAGE
}

log() {
  printf '[reachy-mini-deamon-systemd] %s\n' "$*"
}

die() {
  printf '[reachy-mini-deamon-systemd] ERROR: %s\n' "$*" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --package)
      [[ $# -ge 2 ]] || die "--package requires a value"
      PACKAGE_SPEC="$2"
      shift 2
      ;;
    --executable)
      [[ $# -ge 2 ]] || die "--executable requires a value"
      EXECUTABLE_NAME="$2"
      shift 2
      ;;
    --service)
      [[ $# -ge 2 ]] || die "--service requires a value"
      SERVICE_NAME="$2"
      shift 2
      ;;
    --user)
      [[ $# -ge 2 ]] || die "--user requires a value"
      RUN_USER="$2"
      shift 2
      ;;
    --no-start)
      START_SERVICE=0
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "unknown option: $1"
      ;;
  esac
done

command -v getent >/dev/null 2>&1 || die "getent is required"
command -v systemctl >/dev/null 2>&1 || die "systemctl is required"
command -v python3 >/dev/null 2>&1 || die "python3 is required"

PASSWD_ENTRY="$(getent passwd "$RUN_USER" || true)"
[[ -n "$PASSWD_ENTRY" ]] || die "user '$RUN_USER' was not found"

RUN_HOME="$(printf '%s' "$PASSWD_ENTRY" | cut -d: -f6)"
RUN_GROUP="$(id -gn "$RUN_USER")"
[[ -n "$RUN_HOME" && -d "$RUN_HOME" ]] || die "home directory for user '$RUN_USER' was not found"

as_root() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  else
    sudo "$@"
  fi
}

as_user() {
  local target_uid
  target_uid="$(id -u "$RUN_USER")"
  if [[ "$(id -u)" -eq "$target_uid" ]]; then
    "$@"
  else
    sudo -H -u "$RUN_USER" "$@"
  fi
}

find_pipx() {
  local found=""
  found="$(as_user bash -lc 'command -v pipx || true')"
  if [[ -n "$found" ]]; then
    printf '%s\n' "$found"
    return 0
  fi

  if [[ -x "$RUN_HOME/.local/bin/pipx" ]]; then
    printf '%s\n' "$RUN_HOME/.local/bin/pipx"
    return 0
  fi

  if command -v pipx >/dev/null 2>&1; then
    command -v pipx
    return 0
  fi

  return 1
}

ensure_pipx() {
  if PIPX_BIN="$(find_pipx)"; then
    return 0
  fi

  log "pipx not found; installing pipx"
  if command -v apt-get >/dev/null 2>&1; then
    as_root apt-get update
    as_root apt-get install -y pipx
  else
    as_user python3 -m pip install --user pipx
  fi

  PIPX_BIN="$(find_pipx)" || die "pipx installation completed, but pipx was not found"
}

ensure_pipx

USER_BIN="$RUN_HOME/.local/bin"
EXEC_PATH="$USER_BIN/$EXECUTABLE_NAME"
UNIT_PATH="/etc/systemd/system/${SERVICE_NAME}.service"
TMP_UNIT="$(mktemp)"
trap 'rm -f "$TMP_UNIT"' EXIT

log "installing package with pipx: $PACKAGE_SPEC"
as_user env PATH="$USER_BIN:/usr/local/bin:/usr/bin:/bin" "$PIPX_BIN" install --force "$PACKAGE_SPEC"

[[ -x "$EXEC_PATH" ]] || die "expected executable was not found at $EXEC_PATH"

cat > "$TMP_UNIT" <<UNIT
[Unit]
Description=Reachy Mini daemon
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=$RUN_USER
Group=$RUN_GROUP
WorkingDirectory=$RUN_HOME
Environment=PATH=$USER_BIN:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
ExecStart=$EXEC_PATH
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
UNIT

log "writing systemd unit: $UNIT_PATH"
as_root install -m 0644 "$TMP_UNIT" "$UNIT_PATH"

log "reloading systemd"
as_root systemctl daemon-reload

log "enabling ${SERVICE_NAME}.service"
as_root systemctl enable "${SERVICE_NAME}.service"

if [[ "$START_SERVICE" -eq 1 ]]; then
  log "starting ${SERVICE_NAME}.service"
  as_root systemctl restart "${SERVICE_NAME}.service"
  as_root systemctl --no-pager --full status "${SERVICE_NAME}.service"
else
  log "service was enabled but not started because --no-start was used"
fi
