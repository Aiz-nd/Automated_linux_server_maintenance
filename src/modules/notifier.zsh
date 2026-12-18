#!/usr/bin/env zsh
_notifier_has_credentials() {
  local token="${TELEGRAM_BOT_TOKEN:-}"
  local chat_id="${TELEGRAM_CHAT_ID:-}"

  [[ -n "$token" && -n "$chat_id" ]] || return 1
  [[ "$token" != *"PASTE_"* && "$chat_id" != *"PASTE_"* ]] || return 1
  return 0
}


_notifier_print_local() {
  print -r -- ""
  print -r -- "$1"
}


send_report() {
  local report="$1"

  if [[ "$DRY_RUN" == "true" ]]; then
    log_info "Dry run: printing report locally (Telegram not contacted)"
    _notifier_print_local "$report"
    return 0
  fi

  if ! _notifier_has_credentials; then
    log_warn "Telegram credentials are missing; printing report locally"
    _notifier_print_local "$report"
    return 0
  fi

  local response http_code
  response="$(curl -sS --max-time 20 -w '\n%{http_code}' \
    -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
    --data-urlencode "chat_id=${TELEGRAM_CHAT_ID}" \
    --data-urlencode "text=${report}" 2>&1)" || {
      log_error "Telegram request failed: ${response}"
      _notifier_print_local "$report"
      return 0
    }

  http_code="${response##*$'\n'}"
  if [[ "$http_code" == "200" ]]; then
    log_info "Report sent to Telegram"
  else
    log_error "Telegram API returned HTTP ${http_code}"
    log_error "Telegram response: ${response%$'\n'*}"
    _notifier_print_local "$report"
  fi

  return 0
}
