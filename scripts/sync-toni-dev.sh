#!/bin/sh
# Bring toni-dev up to date: merge upstream dev, then every feature branch pushed to the fork.
# Usage: scripts/sync-toni-dev.sh [--push]
# Run it from a checkout of toni-dev with a clean tree. Nothing is reset or force-pushed:
# toni-dev is a normal long-lived branch, so `git pull` works on every machine.
set -e

BRANCH=toni-dev
FORK=tonigi
# Feature branches (on $FORK) to integrate. Add new ones here; drop them once upstream merges them.
FEATURES="feat/hangman feat/typingtutor feat/voicedebug feat/italian-locale feat/connect4 fix/mazeweb-duplicate-player-spawn"

merge() {
	echo "merging $1"
	if ! git merge --no-ff --no-edit "$1"; then
		# rerere may already have replayed a recorded resolution: stage it and commit
		if git rerere remaining | grep -q .; then
			echo "conflict in $1: resolve, commit, rerun (rerere remembers)"; exit 1
		fi
		git add -u && git commit --no-edit
	fi
}

main() {
	[ "$(git branch --show-current)" = "$BRANCH" ] || { echo "ERROR: check out $BRANCH first"; exit 1; }
	[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "ERROR: working tree not clean"; exit 1; }
	git config rerere.enabled true
	git fetch origin
	git fetch "$FORK"
	git merge --ff-only "$FORK/$BRANCH" 2>/dev/null || true
	merge origin/dev
	for f in $FEATURES; do
		merge "$FORK/$f"
	done
	if [ "$1" = "--push" ]; then
		git push "$FORK" "$BRANCH"
	fi
}

main "$@"
