#!/bin/sh
# The uploadpack.packObjectsHook of Forgejo (see the service forgejo of
# compose.yaml). git upload-pack runs this script in place of
# `git pack-objects` for each clone and fetch, with the command as arguments.
# git upload-pack sends the stderr of the script to the client, which shows
# each line with the prefix "remote:". Write to stderr only: stdout is the
# pack.
#
# The script shows one file of banners/, at random. Without a file, the clone
# works, with no banner.
banner=$(ls /etc/forgejo-banner/banners/*.txt 2>/dev/null |
	awk -v seed="$$" 'BEGIN { srand(seed) } { f[NR] = $0 } END { if (NR) print f[int(rand() * NR) + 1] }')
if [ -n "$banner" ] && [ -r "$banner" ]; then
	cat "$banner" >&2
fi
exec "$@"
