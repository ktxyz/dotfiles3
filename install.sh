#!/bin/sh
# Install packages, link configs into ~ and build the bar's status program. Safe to run again.
set -eu

cd "$(dirname "$0")"

# All package lists, without comments and blank lines.
wanted=$(sed 's/#.*//' packages/*.txt | xargs -n1 | sort -u)

# pacman -T prints the packages that are not installed (and exits non-zero).
missing=$(printf '%s\n' "$wanted" | xargs pacman -T || true)

if [ -n "$missing" ]; then
	printf 'Installing:\n%s\n' "$missing"
	# Unquoted on purpose: one argument per package.
	sudo pacman -S --needed $missing
fi

# Link files, not directories, so programs cannot write new files into the repo.
# stow stops without changing anything if a real file is in the way.
stow --no-folding --restow --dir=. --target="$HOME" home

make -C src/status install

# Only on machines that also have Plasma.
if command -v kwriteconfig6 >/dev/null; then ./plasma-rules.sh; fi

echo 'Done.'
