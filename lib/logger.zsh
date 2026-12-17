#!/usr/bin/env zsh


#choosing the log file: if root /var/log else /tmp

if [[ -z "${LOG_FILE:-}" ]]; then
    if ((EUID -eq 0)); then
        LOG_FILE="/var/log/server-maintenance.log"
    else
        LOG_FILE= "${TMPDIR:-/tmp}/server-maintenance.log"    
    fi
fi

#check if directory exist
if [[ ! -d "${LOG_FILE:h}" ]]; then
  mkdir -p -- "${LOG_FILE:h}" 2>/dev/null || true
fi

if [[ ! -w "${LOG_FILE:h}" ]]; then
  LOG_FILE="${TMPDIR:-/tmp}/server-maintenance.log"
fi

#log level message

_log() {
  local level="$1"
  shift
  local message="$*" #$* allign arguments in one line
  local line
  line="$(date '+%Y-%m-%d %H:%M:%S') [$level] $message"
  print -r -- "$line"
  print -r -- "$line" >> "$LOG_FILE" 2>/dev/null || true
}

log_info() {
  _log "INFO" "$@" #$@ keep every argument separate

}

log_warn() {
  _log "WARN" "$@"
}

log_error() {
  _log "ERROR" "$@"
}