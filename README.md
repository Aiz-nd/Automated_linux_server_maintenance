A linux server maintenance project that check server resources and services, clean up the tmp files, send alarms if any errors that would make server cruches and it runs automatically with systemd timer 


## What it does

Every day (through a systemd timer) the job:

1. **Checks health** - reads CPU usage from `/proc/stat`, RAM usage from
   `free`, and root filesystem usage from `df`, then compares each value with
   a configurable threshold.
2. **Checks services** - runs `systemctl is-active --quiet` for every service
   listed in `SERVICES`.
3. **Cleans old files** - uses `find` to delete regular files older than
   `MAX_AGE_DAYS` inside the configured `CLEANUP_DIRS`.
4. **Sends a report** - posts the combined result to Telegram with `curl`. If
   credentials are missing, or if the job runs with `--dry-run`, the report is
   printed locally instead.



## Requirements

- A Linux server with **systemd** (Ubuntu, Debian, Fedora, RHEL, etc.)
- **Zsh 5.8 or newer**
- Standard utilities:
  - `free` from `procps`
  - `find` from `findutils`
  - `df`, `date`, `hostname` from `coreutils`
  - `curl`
- Root access for installation
- A Telegram bot (optional; without it the report is printed locally)
