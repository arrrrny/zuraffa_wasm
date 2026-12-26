#!/bin/sh
# local_ci.sh — this repo's CI gate adapter. The engine is zuraffa_ci; the
# activation contract is zci_engine.sh (ZURAFFA_CI_VERSION pin, ^1.5.7 here),
# then every argument and the exit code are handed to it (0 pass, 1 failed,
# 2 config, 3 inconclusive, 4 hung).
set -eu
: "${ZURAFFA_CI_VERSION:=^1.5.7}"
export ZURAFFA_CI_VERSION
. "$(dirname "$0")/zci_engine.sh"
zci_engine_guard || exit 2
exec dart run zuraffa_ci:local_ci "$@"
