#!/usr/bin/env bash
# shellcheck shell=bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GUARD="$ROOT/bin/git-guard.sh"
TMP="$(mktemp -d)"
PASS=0
FAIL=0

cleanup() {
    rm -rf "$TMP"
}
trap cleanup EXIT

pass() { PASS=$((PASS + 1)); printf 'ok - %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'not ok - %s\n' "$1" >&2; }

run_in_dir() {
    local dir="$1"
    shift
    ( cd "$dir" && "$@" )
}

expect_status() {
    local name="$1"
    local want="$2"
    shift 2
    local got=0
    "$@" >/dev/null 2>&1 || got=$?
    if [[ "$got" -eq "$want" ]]; then
        pass "$name"
    else
        fail "$name (wanted $want, got $got)"
    fi
}

expect_output() {
    local name="$1"
    local needle="$2"
    shift 2
    local out
    out="$("$@" 2>&1)" || true
    if [[ "$out" == *"$needle"* ]]; then
        pass "$name"
    else
        fail "$name"
    fi
}

mkdir -p "$TMP/empty"
expect_status "help exits zero" 0 "$GUARD" --help
expect_output "help prints usage" "Usage: git-guard.sh" "$GUARD" --help
expect_status "unknown argument fails" 1 "$GUARD" --bogus

expect_status "outside repo fails" 1 run_in_dir "$TMP/empty" "$GUARD"

git init --bare "$TMP/remote.git" >/dev/null 2>&1
git init "$TMP/work" >/dev/null 2>&1
git -C "$TMP/work" symbolic-ref HEAD refs/heads/main
expect_status "protected branch fails" 1 run_in_dir "$TMP/work" "$GUARD" --branch main --remote origin

git -C "$TMP/work" symbolic-ref HEAD refs/heads/topic/archive
git -C "$TMP/work" remote add origin "$TMP/remote.git"
expect_status "missing remote branch fails" 1 run_in_dir "$TMP/work" "$GUARD" --branch topic/archive --remote origin
expect_output "unknown remote message" "unknown remote: backup" run_in_dir "$TMP/work" "$GUARD" --branch topic/archive --remote backup
expect_output "dry run reports missing branch" "remote branch missing" run_in_dir "$TMP/work" "$GUARD" --branch topic/archive --remote origin

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
