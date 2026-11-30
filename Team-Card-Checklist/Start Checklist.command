#!/bin/bash
cd -- "$(dirname -- "$0")" || exit 1
if ! command -v python3 >/dev/null; then
    printf 'Python 3 is required for online import. Press Return to close.\n'
    read -r
    exit 1
fi
exec python3 server.py "$@"
