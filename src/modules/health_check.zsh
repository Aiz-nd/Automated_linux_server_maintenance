#!/usr/bin/env zsh

#cpu, ram, disk checks


_health_cpu_usage() {
  local -a first second
  local -i i total_first=0 total_second=0
  local -i idle_first=0 idle_second=0
  local -i total_delta idle_delta

  #read -A split one line into an array with using whitespaces.
  read -rA first < /proc/stat || return 1
  for (( i = 2; i <= 9; i++ )); do
    (( total_first += first[i] ))
  done
  idle_first=$(( first[5] + first[6] ))

  sleep 1

  read -rA second < /proc/stat || return 1
  for (( i = 2; i <= 9; i++ )); do
    (( total_second += second[i] ))
  done
  idle_second=$(( second[5] + second[6] ))

  total_delta=$(( total_second - total_first ))
  idle_delta=$(( idle_second - idle_first ))
  (( total_delta > 0 )) || return 1

  # Busy time is everything that was not idle (or waiting on I/O).
  print -r -- "$(( (100 * (total_delta - idle_delta)) / total_delta ))"
}

_health_ram_usage() {
  command -v free >/dev/null 2>&1 || return 1
  free | awk '/^Mem:/ { if ($2 > 0) printf "%d\n", ($3 / $2) * 100; else print 0 }'
}

_health_disk_usage() {
  df -P / | awk 'NR == 2 { gsub(/%/, "", $5); print $5 }'
}

_health_add_metric() {
  local name="$1"
  local usage="$2"
  local limit="$3"
  if [[ "$usage" != <-> ]]; then
    add_report_line "  ${name} unknown (no data)"
    log_warn "Could not read ${name} usage"
    return 0
  fi

  local -i usage_value=$usage
  local -i limit_value=$limit
  local state="OK"

  if (( usage_value > limit_value )); then
    state="WARNING"
    log_warn "${name} usage is ${usage_value}% (threshold ${limit_value}%)"
  fi

  add_report_line "$(printf '  %-4s %3d%%  (limit %3d%%)  %s' \
    "$name" "$usage_value" "$limit_value" "$state")"
}


run_health_check() {
  add_report_line "Health Check"

  local cpu_usage="" ram_usage="" disk_usage=""

  cpu_usage="$(_health_cpu_usage)" || cpu_usage=""
  ram_usage="$(_health_ram_usage)" || ram_usage=""
  disk_usage="$(_health_disk_usage)" || disk_usage=""

  _health_add_metric "CPU" "$cpu_usage" "$CPU_THRESHOLD"
  _health_add_metric "RAM" "$ram_usage" "$RAM_THRESHOLD"
  _health_add_metric "Disk" "$disk_usage" "$DISK_THRESHOLD"
}



