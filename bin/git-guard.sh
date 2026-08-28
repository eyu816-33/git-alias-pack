#!/usr/bin/env bash
# shellcheck shell=bash
set -euo pipefail

PROTECTED_PATTERNS='^(main|master|trunk|release/.*)$'
REMOTE="${GIT_GUARD_REMOTE:-origin}"
BRANCH=""
DRY_RUN=0

usage() {
    cat <<'EOF'
Usage: git-guard.sh [--remote NAME] [--branch NAME] [--dry-run]

Refuse unsafe force pushes, then push with --force-with-lease.
EOF
}

die() {
    printf 'git-guard: %s\n' "$*" >&2
    exit 1
}

while (($# > 0)); do
    case "$1" in
        --remote)
            [[ $# -ge 2 ]] || die "missing value for --remote"
            REMOTE="$2"
            shift 2
            ;;
        --branch)
            [[ $# -ge 2 ]] || die "missing value for --branch"
            BRANCH="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "unknown argument: $1"
            ;;
    esac
done

command -v git >/dev/null 2>&1 || die "git not found"
git rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository"

if [[ -z "$BRANCH" ]]; then
    BRANCH="$(git symbolic-ref --short -q HEAD)" || die "detached HEAD; pass --branch"
fi

[[ -n "$BRANCH" ]] || die "empty branch name"
[[ "$BRANCH" =~ $PROTECTED_PATTERNS ]] && die "protected branch: $BRANCH"

git remote get-url "$REMOTE" >/dev/null 2>&1 || die "unknown remote: $REMOTE"

if [[ -n "$(git status --porcelain)" ]]; then
    die "working tree is dirty"
fi

if ! git ls-remote --exit-code --heads "$REMOTE" "$BRANCH" >/dev/null 2>&1; then
    die "remote branch missing: $REMOTE/$BRANCH"
fi

if ((DRY_RUN)); then
    printf 'would push --force-with-lease %s %s\n' "$REMOTE" "$BRANCH"
    exit 0
fi

git push --force-with-lease="$BRANCH" "$REMOTE" "$BRANCH"
