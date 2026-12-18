#!/usr/bin/env zsh
setopt errexit nounset pipefail null_glob

SCRIPT_DIR="${0:A:h}"
PROJECT_ROOT="${SCRIPT_DIR:h}"

CONFIG_FILE="${PROJECT_ROOT}/config/maintenance.conf"
ENV_FILE="${PROJECT_ROOT}/config/.env"

#Defaults that keeps the script usable.
CPU_THRESHOLD=80
RAM_THRESHOLD=85
DISK_THRESHOLD=90
SERVICES="nginx ssh cron"
CLEANUP_DIRS="/tmp"
MAX_AGE_DAYS=7
# Safe default: nothing is deleted or sent until the config enables live runs.
DRY_RUN=true
TELEGRAM_BOT_TOKEN=""
TELEGRAM_CHAT_ID=""

typeset -ga REPORT_LINES=()

add_report_line() {
  REPORT_LINES+=("$1")
}


add_report_line() {
  REPORT_LINES+=("$1")
}

usage() {
  cat <<'EOF'
Usage: main.zsh [OPTIONS]

Run the server maintenance checks and send one summary report.

Options:
  --dry-run   Show what would be done; do not delete files or contact Telegram.
  -h, --help  Show this help message.
EOF
}

CONFIG_LOADED=false
if [[ -f "$CONFIG_FILE" ]]; then
  source "$CONFIG_FILE"
  CONFIG_LOADED=true
fi

ENV_LOADED=false
if [[ -f "$ENV_FILE" ]]; then
  source "$ENV_FILE"
  ENV_LOADED=true
fi

source "${PROJECT_ROOT}/lib/logger.zsh"
source "${PROJECT_ROOT}/src/modules/health_check.zsh"
source "${PROJECT_ROOT}/src/modules/service_check.zsh"
source "${PROJECT_ROOT}/src/modules/cleanup.zsh"
source "${PROJECT_ROOT}/src/modules/notifier.zsh"


if [[ "$CONFIG_LOADED" != "true" ]]; then
  log_warn "Configuration file not found: ${CONFIG_FILE} (using defaults)"
fi
if [[ "$ENV_LOADED" != "true" ]]; then
  log_warn "Environment file not found: ${ENV_FILE} (Telegram disabled)"
fi

while (( $# > 0 )); do
  case "$1" in
    --dry-run)
      DRY_RUN=true
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      print -u2 -- "Unknown option: $1"
      usage >&2
      exit 2
      ;;
  esac
  shift
done


DRY_RUN="${DRY_RUN:l}"

MODE="LIVE"
if [[ "$DRY_RUN" == "true" ]]; then
  MODE="DRY RUN"
fi

add_report_line "Server Maintenance Report"
add_report_line "Host: $(hostname 2>/dev/null || print unknown)"
add_report_line "Time: $(date '+%Y-%m-%d %H:%M:%S %Z')"
add_report_line "Mode: ${MODE}"
add_report_line ""

run_health_check
add_report_line ""
run_service_check
add_report_line ""
run_cleanup
add_report_line ""
add_report_line "Log file: ${LOG_FILE}"

report_text="$(printf '%s\n' "${REPORT_LINES[@]}")"

send_report "$report_text"

