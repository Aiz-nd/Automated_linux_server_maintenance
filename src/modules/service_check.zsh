#!/usr/bin/env zsh

run_service_check() {
  add_report_line "Service Check"

  # Containers and minimal systems don't have systemd installed.
  if ! command -v systemctl >/dev/null 2>&1; then
    add_report_line "  systemctl not found - check skipped"
    log_warn "systemctl not found; service check skipped"
    return 0
  fi
local -a services
  if [[ -n "${SERVICES//[[:space:]]/}" ]]; then
    services=("${=SERVICES}")
  else
    services=()
  fi

  if (( ${#services} == 0 )); then
    add_report_line "  No services configured"
    return 0
  fi

  local -a stopped
  local service state
  local -i active=0

  for service in "${services[@]}"; do
    if systemctl is-active --quiet "$service" 2>/dev/null; then
      (( active += 1 ))
    else
      # Ask again to show "inactive", "failed", etc. in the report.
      state="$(systemctl is-active "$service" 2>/dev/null || true)"
      stopped+=("${service} (${state:-unknown})")
      log_warn "Service '${service}' is not active (${state:-unknown})"
    fi
  done

  add_report_line "  ${active}/${#services} monitored services active"

  if (( ${#stopped} == 0 )); then
    add_report_line "  All monitored services are running"
  else
    local entry
    for entry in "${stopped[@]}"; do
      add_report_line "  - NOT ACTIVE: ${entry}"
    done
  fi
}
