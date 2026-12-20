#!/usr/bin/env bash
set -euo pipefail

snapshot=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
options=(-rlt --safe-links --omit-dir-times --itemize-changes --checksum)

case "${1:---dry-run}" in
  --dry-run)
    rsync "${options[@]}" --dry-run -- "$snapshot/home/" "$HOME/"
    ;;
  --apply)
    if (( EUID == 0 )) || ! command -v omarchy >/dev/null; then
      printf 'Run this as your regular user on Omarchy.\n' >&2
      exit 1
    fi

    backup=$(mktemp -d "$HOME/omarchy-before-restore.XXXXXXXX")
    printf 'Replaced files will be saved under %s\n' "$backup"
    rsync "${options[@]}" --backup --backup-dir="$backup" -- "$snapshot/home/" "$HOME/"
    ;;
  *)
    printf 'Usage: %s [--dry-run | --apply]\n' "$0" >&2
    exit 2
    ;;
esac
