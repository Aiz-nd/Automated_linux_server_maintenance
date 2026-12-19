#!/usr/bin/env zsh
# uninstall.zsh - remove the maintenance job, timer and installed files.
setopt errexit nounset pipefail null_glob

SCRIPT_DIR="${0:A:h}"
PROJECT_ROOT="$SCRIPT_DIR"
INSTALL_DIR="/opt/server-maintenance"
SYSTEMD_DIR="/etc/systemd/system"
SERVICE_NAME="server-maintenance.service"
TIMER_NAME="server-maintenance.timer"

source "${PROJECT_ROOT}/lib/logger.zsh"

if (( EUID != 0 )); then
  log_error "This uninstaller must run as root. Try: sudo ./uninstall.zsh"
  exit 1
fi

if command -v systemctl >/dev/null 2>&1; then
  log_info "Stopping and disabling ${TIMER_NAME}"
  systemctl disable --now "$TIMER_NAME" 2>/dev/null || true
fi

typeset unit
for unit in "$SERVICE_NAME" "$TIMER_NAME"; do
  if [[ -f "${SYSTEMD_DIR}/${unit}" ]]; then
    rm -f -- "${SYSTEMD_DIR}/${unit}"
    log_info "Removed ${SYSTEMD_DIR}/${unit}"
  fi
done

if command -v systemctl >/dev/null 2>&1; then
  systemctl daemon-reload 2>/dev/null || true
  systemctl reset-failed "$SERVICE_NAME" 2>/dev/null || true
fi

# Guard the rm -rf so a bad variable can never delete a wider path.
if [[ -d "$INSTALL_DIR" ]]; then
  if [[ "$INSTALL_DIR" != "/opt/server-maintenance" ]]; then
    log_error "Refusing to remove unexpected path: ${INSTALL_DIR}"
    exit 1
  fi
  rm -rf -- "$INSTALL_DIR"
  log_info "Removed ${INSTALL_DIR}"
fi

log_info "Uninstall complete. The log file /var/log/server-maintenance.log was kept."
