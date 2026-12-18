#!/usr/bin/env zsh

_cleanup_one_dir() {
  local dir="$1"
  local -i found=0 removed=0 failed=0
  local file

  while IFS= read -r file; do
    (( found += 1 ))

    if [[ "$DRY_RUN" == "true" ]]; then
      log_info "DRY RUN: would delete ${file}"
    elif rm -f -- "$file"; then
      (( removed += 1 ))
    else
      (( failed += 1 ))
      log_error "Could not delete ${file}"
    fi
  done < <(find "$dir" -xdev -type f -mtime +"$MAX_AGE_DAYS" -print 2>/dev/null)

  if (( found == 0 )); then
    add_report_line "  ${dir}: no files older than the ${MAX_AGE_DAYS}-day limit"
  elif [[ "$DRY_RUN" == "true" ]]; then
    add_report_line "  ${dir}: ${found} old file(s) would be deleted (dry run)"
  else
    add_report_line "  ${dir}: deleted ${removed} of ${found} old file(s)"
  fi

  if (( failed > 0 )); then
    add_report_line "  ${dir}: ${failed} file(s) could not be deleted"
  fi
}

# Public entry point used by main.zsh.
run_cleanup() {
  add_report_line "Cleanup"

  if [[ "$MAX_AGE_DAYS" != <-> ]]; then
    add_report_line "  Invalid MAX_AGE_DAYS: ${MAX_AGE_DAYS}"
    log_error "MAX_AGE_DAYS must be a whole number of days"
    return 0
  fi
  if (( MAX_AGE_DAYS < 1 )); then
    add_report_line "  MAX_AGE_DAYS must be at least 1"
    log_error "Refusing to clean up with MAX_AGE_DAYS=${MAX_AGE_DAYS}"
    return 0
  fi

  local -a dirs
  if [[ -n "${CLEANUP_DIRS//[[:space:]]/}" ]]; then
    dirs=("${=CLEANUP_DIRS}")
  else
    dirs=()
  fi

  if (( ${#dirs} == 0 )); then
    add_report_line "  No cleanup directories configured"
    return 0
  fi

  local dir
  for dir in "${dirs[@]}"; do
    # Safety checks: only absolute, existing directories, and never "/".
    if [[ "$dir" != /* || "$dir" == "/" ]]; then
      add_report_line "  Refused unsafe path: ${dir}"
      log_warn "Refusing cleanup directory '${dir}' (must be absolute and not /)"
      continue
    fi
    if [[ ! -d "$dir" ]]; then
      add_report_line "  ${dir}: not found (skipped)"
      log_warn "Cleanup directory does not exist: ${dir}"
      continue
    fi

    _cleanup_one_dir "$dir"
  done
}
