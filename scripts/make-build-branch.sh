#!/bin/sh
# Rebuild the disposable integration branch: upstream dev + all feature branches.
# Usage: scripts/make-build-branch.sh [--push]
# Run from the main checkout; the build branch lives in the ../sugarizer-build worktree.
# Never commit on the build branch: it is thrown away and recreated on every run.
set -e

BUILD=disposable-build-branch-dev
WT=../sugarizer-build
FEATURES="feat/ci-electron-build feat/hangman feat/typingtutor feat/voicedebug feat/italian-locale feat/connect4 fix/i18next-fallback fix/mazeweb-duplicate-player-spawn"

main() {
	git config rerere.enabled true
	git fetch origin
	git fetch tonigi
	git branch -f dev origin/dev 2>/dev/null || git fetch origin dev:dev
	[ -d "$WT" ] || git worktree add "$WT" -B "$BUILD" dev
	cd "$WT"
	git switch -q "$BUILD"
	git reset -q --hard dev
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
