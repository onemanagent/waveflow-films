#!/usr/bin/env bash
# Tells Waveflow how a job is going. A lost message never stops the drawing; a 404 does (exit 9): the film was deleted.
[ -n "$1" ] && [ -s "${2:-}" ] || exit 0
code=$(curl -sS -m 20 -o /dev/null -w '%{http_code}' -H "@$2" -H 'content-type: application/json' --data "$3" "$1/progress") || true
[ "$code" != 404 ] || exit 9
