#!/usr/bin/env zsh
# run_tests.zsh - syntax-check every script and run the job in dry-run mode.
setopt errexit nounset pipefail null_glob

SCRIPT_DIR="${0:A:h}"
PROJECT_ROOT="${SCRIPT_DIR:h}"

typeset -i checked=0
typeset -i failures=0

print "==> Zsh syntax check"

# The `(f)` flag splits the command output on newlines into an array.
typeset -a zsh_files
zsh_files=("${(@f)$(find "$PROJECT_ROOT" -type f -name '*.zsh' | sort)}")

if (( ${#zsh_files} == 0 )); then
  print "FAIL: no .zsh files found under ${PROJECT_ROOT}"
  exit 1
fi

typeset file
for file in "${zsh_files[@]}"; do
  if zsh -n "$file"; then
    print "  OK   ${file#$PROJECT_ROOT/}"
  else
    print "  FAIL ${file#$PROJECT_ROOT/}"
    (( failures += 1 ))
  fi
  (( checked += 1 ))
done

print ""
print "==> Dry-run execution"

typeset output
if output="$(zsh "${PROJECT_ROOT}/src/main.zsh" --dry-run 2>&1)"; then
  print -r -- "$output"
  if [[ "$output" == *"Server Maintenance Report"* && "$output" == *"Health Check"* ]]; then
    print "  OK   report generated in dry-run mode"
  else
    print "  FAIL report is missing expected sections"
    (( failures += 1 ))
  fi
else
  print -r -- "$output"
  print "  FAIL main.zsh --dry-run exited with an error"
  (( failures += 1 ))
fi

print ""
print "==> Summary: ${checked} script(s) checked, ${failures} failure(s)"

if (( failures > 0 )); then
  exit 1
fi

print "All tests passed."
