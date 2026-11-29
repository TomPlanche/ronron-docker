#!/bin/sh
# The uploadpack.packObjectsHook of Forgejo (see the service forgejo of
# compose.yaml). git upload-pack runs this script in place of
# `git pack-objects` for each clone and fetch, with the command as arguments,
# in the folder of the repository. git upload-pack sends the stderr of the
# script to the client, which shows each line with the prefix "remote:".
# Write to stderr only: stdout is the pack.
#
# The banner of a repository is its file .forgejo/banner.txt, on the default
# branch (HEAD). Without this file, the script shows one file of banners/, at
# random. Without a file there either, the clone works, with no banner.

repo_banner=HEAD:.forgejo/banner.txt
max_bytes=16384
max_lines=60

# The file of the repository comes from its owner, not from this repository:
# keep the text, the tabs and the UTF-8 characters, but remove the control
# characters (C0 apart from the tab and the line feed, DEL, and C1 in UTF-8).
# An escape sequence could change the terminal of the person who clones.
show_repo_banner() {
	c1=$(printf '\302[\200-\237]')
	git cat-file blob "$repo_banner" 2>/dev/null |
		head -c "$max_bytes" |
		head -n "$max_lines" |
		LC_ALL=C sed "s/$c1//g" |
		LC_ALL=C tr -d '\000-\010\013-\037\177'
}

# The random number comes from /dev/urandom: with srand(PID), busybox awk
# gives the same file to clones close in time.
show_random_banner() {
	random=$(od -An -N4 -tu4 /dev/urandom 2>/dev/null | tr -d ' ')
	banner=$(ls /etc/forgejo-banner/banners/*.txt 2>/dev/null |
		awk -v r="${random:-0}" '{ f[NR] = $0 } END { if (NR) print f[r % NR + 1] }')
	if [ -n "$banner" ] && [ -r "$banner" ]; then
		cat "$banner"
	fi
}

if [ "$(git cat-file -t "$repo_banner" 2>/dev/null)" = blob ]; then
	show_repo_banner >&2
else
	show_random_banner >&2
fi
exec "$@"
