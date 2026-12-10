#!/bin/sh
# Rebuild the disposable integration branch: upstream dev + all feature branches.
# Usage: scripts/make-build-branch.sh [--push]
# The build branch lives in the .build/branch worktree of the main checkout (git-ignored).
# Never commit on the build branch: it is thrown away and recreated on every run.
set -e

BUILD=disposable-build-branch-dev
MAIN=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")
WT=$MAIN/.build/branch
FEATURES="feat/ci-electron-build feat/hangman feat/typingtutor feat/voicedebug feat/italian-locale feat/connect4 fix/i18next-fallback fix/mazeweb-duplicate-player-spawn"

main() {
	cd "$MAIN"
	git config rerere.enabled true
	git fetch origin
	git fetch tonigi
	[ -d "$WT" ] || git worktree add "$WT" -B "$BUILD" origin/dev
	cd "$WT"
	git switch -q "$BUILD"
	git reset -q --hard origin/dev
	for f in $FEATURES; do
		echo "merging $f"
		if ! git merge --no-ff --no-edit "$f"; then
			# rerere may already have replayed a recorded resolution: stage it and commit
			if git rerere remaining | grep -q .; then
				echo "conflict in $f: resolve, commit, rerun (rerere remembers)"; exit 1
			fi
			git add -u && git commit --no-edit
		fi
	done
	if [ "$1" = "--push" ]; then
		git push --force-with-lease tonigi "$BUILD"
	fi
}

main "$@"
