# git-alias-pack

Git aliases for log archaeology and archive work, plus a force-push guard that refuses protected branches and stale leases.

The pack is an include file. Drop it next to your main config, then point `[include]` at it.

## What it does

- Short status, branch, and log views for scanning old history.
- Archive helpers for listing tags, release refs, and packed objects.
- `pushf` runs `bin/git-guard.sh` instead of raw force push.
- Guard rejects `main`, `master`, `trunk`, and `release/*`.
- Guard requires a clean tree and a remote branch that already exists.
- Works with Bash and Git; no plugins.

## Wire it up

```gitconfig
[include]
    path = git/aliases.gitconfig
```

Then check the aliases:

```sh
git config --get-regexp '^alias\.'
git lg --all
```

Force-push a topic branch through the guard:

```sh
git pushf
git pushf --remote upstream --branch topic/archive
```

## Caveats

- The guard does not replace review; it only blocks obvious unsafe pushes.
- Protected branch names are a fixed list in the script.
- Aliases assume a normal `origin` remote unless you pass `--remote`.
- `pushf` expects the guard script to be reachable from the current repo.

## Tests

```sh
bash tests/run-tests.sh
```
