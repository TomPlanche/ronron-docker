#!/bin/sh
# The uploadpack.packObjectsHook of Forgejo (see the service forgejo of
# compose.yaml). git upload-pack runs this script in place of
# `git pack-objects` for each clone and fetch, with the command as arguments.
# git upload-pack sends the stderr of the script to the client, which shows
# each line with the prefix "remote:". Write to stderr only: stdout is the
# pack.
#
# The script shows one file of banners/, at random. Without a file, the clone
# works, with no banner. The random number comes from /dev/urandom: with
# srand(PID), busybox awk gives the same file to clones close in time.
random=$(od -An -N4 -tu4 /dev/urandom 2>/dev/null | tr -d ' ')
banner=$(ls /etc/forgejo-banner/banners/*.txt 2>/dev/null |
	awk -v r="${random:-0}" '{ f[NR] = $0 } END { if (NR) print f[r % NR + 1] }')
if [ -n "$banner" ] && [ -r "$banner" ]; then
	cat "$banner" >&2
fi
exec "$@"
