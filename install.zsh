#!/usr/bin/env zsh
# install.zsh - install the maintenance job and its systemd timer.
setopt errexit nounset pipefail null_glob

SCRIPT_DIR="${0:A:h}"
PROJECT_ROOT="$SCRIPT_DIR"
INSTALL_DIR="/opt/server-maintenance"
SYSTEMD_DIR="/etc/systemd/system"
SERVICE_NAME="server-maintenance.service"
TIMER_NAME="server-maintenance.timer"

source "${PROJECT_ROOT}/lib/logger.zsh"

if (( EUID != 0 )); then
  log_error "This installer must run as root. Try: sudo ./install.zsh"
  exit 1
fi

if ! command -v systemctl >/dev/null 2>&1; then
  log_error "systemctl not found. This installer needs a systemd-based Linux host."
  exit 1
fi

typeset -a required_files=(
  "src/main.zsh"
  "lib/logger.zsh"
  "config/maintenance.conf.example"
  "config/.env.example"
  "systemd/${SERVICE_NAME}"
  "systemd/${TIMER_NAME}"
)
typeset file
for file in "${required_files[@]}"; do
  if [[ ! -f "${PROJECT_ROOT}/${file}" ]]; then
    log_error "Missing required file: ${PROJECT_ROOT}/${file}"
    exit 1
  fi
done

log_info "Installing to ${INSTALL_DIR}"

if [[ "$PROJECT_ROOT" == "$INSTALL_DIR" ]]; then
  # Reinstalling from the installed copy: the files are already in place.
  log_info "Running from ${INSTALL_DIR}; skipping file copy"
else
  # Copy each tree's contents. Copying "dir/." (instead of "dir") lets a
  # reinstall merge files without creating nested directories.
  typeset dir
  for dir in src lib systemd tests; do
    install -d -m 755 "${INSTALL_DIR}/${dir}"
    cp -R "${PROJECT_ROOT}/${dir}/." "${INSTALL_DIR}/${dir}/"
  done

  # Copy only the config examples. This keeps a local config/.env or
  # maintenance.conf in the checkout from overwriting installed settings.
  install -d -m 755 "${INSTALL_DIR}/config"
  cp "${PROJECT_ROOT}/config/maintenance.conf.example" \
     "${INSTALL_DIR}/config/maintenance.conf.example"
  cp "${PROJECT_ROOT}/config/.env.example" \
     "${INSTALL_DIR}/config/.env.example"

  cp "${PROJECT_ROOT}/README.md" "${PROJECT_ROOT}/LICENSE" "${INSTALL_DIR}/"
  cp "${PROJECT_ROOT}/install.zsh" "${PROJECT_ROOT}/uninstall.zsh" "${INSTALL_DIR}/"
fi

# All .zsh files are executable so they can be run directly if needed.
find "$INSTALL_DIR" -type f -name '*.zsh' -exec chmod 755 {} +

# Create real config files from the examples on first install. Existing files
# are never overwritten, so reinstalling keeps local settings.
if [[ ! -f "${INSTALL_DIR}/config/maintenance.conf" ]]; then
  cp "${INSTALL_DIR}/config/maintenance.conf.example" \
     "${INSTALL_DIR}/config/maintenance.conf"
  log_info "Created ${INSTALL_DIR}/config/maintenance.conf"
fi
if [[ ! -f "${INSTALL_DIR}/config/.env" ]]; then
  cp "${INSTALL_DIR}/config/.env.example" "${INSTALL_DIR}/config/.env"
  log_info "Created ${INSTALL_DIR}/config/.env (add your Telegram credentials)"
fi

# Keep credentials private even if the .env file already existed.
chmod 600 "${INSTALL_DIR}/config/.env"

chown -R root:root "$INSTALL_DIR"

# Install the systemd units as regular files. Copies are easy to inspect and
# keep working even if the source checkout is moved or deleted.
install -m 644 "${INSTALL_DIR}/systemd/${SERVICE_NAME}" \
  "${SYSTEMD_DIR}/${SERVICE_NAME}"
install -m 644 "${INSTALL_DIR}/systemd/${TIMER_NAME}" \
  "${SYSTEMD_DIR}/${TIMER_NAME}"

log_info "Reloading systemd and enabling the daily timer"
systemctl daemon-reload
systemctl enable --now "$TIMER_NAME"

log_info "Installation complete."
log_info "Edit ${INSTALL_DIR}/config/maintenance.conf and ${INSTALL_DIR}/config/.env, then test with:"
log_info "  sudo ${INSTALL_DIR}/src/main.zsh --dry-run"
log_info "Check the timer with: systemctl list-timers ${TIMER_NAME}"
