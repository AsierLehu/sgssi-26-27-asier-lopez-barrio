#!/bin/bash

set -e

SOURCE="$HOME/Seguridad"
BACKUP_ROOT="/var/tmp/Backups"
TODAY="$(date +%F)"
DESTINATION="$BACKUP_ROOT/$TODAY"

mkdir -p "$BACKUP_ROOT" "$DESTINATION"

PREVIOUS="$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d \
    -name '????-??-??' ! -name "$TODAY" -printf '%f\n' \
    | sort -r | head -n 1)"

if [ -n "$PREVIOUS" ]; then
    rsync -a --link-dest="$BACKUP_ROOT/$PREVIOUS" "$SOURCE/" "$DESTINATION/"
else
    rsync -a "$SOURCE/" "$DESTINATION/"
fi
