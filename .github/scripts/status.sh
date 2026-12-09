#!/usr/bin/env bash
# Lists every document with the status it gives itself and when it last
# changed, so a reader can see at a glance what is unmet, what is still
# a proposal, and what nobody has touched for a while.
#
# Usage: .github/scripts/status.sh [--older-than DAYS] [directory...]
#   --older-than DAYS  only documents whose last commit is at least DAYS
#                      days old: the ones to read against the code first
#   directory          only these of requirements specs plans config ai
#                      findings (default: all six)
#
# The status is read from each document's own metadata line, so this
# prints what the documents claim; it does not judge whether they are
# right. "last change" is the date of the last commit that touched the
# file (uncommitted edits are not counted); a document with no commit
# yet shows "new".
#
# README.md deliberately does not repeat statuses (one source per fact);
# this script is how to see them together without copying them.

set -eu
export LC_ALL=C.UTF-8
cd "$(dirname "$0")/../.."

older=
dirs=()
while [ $# -gt 0 ]; do
	case $1 in
	--older-than)
		if [ $# -lt 2 ] || ! [ "$2" -ge 0 ] 2>/dev/null; then
			echo "status: --older-than needs a number of days" >&2; exit 2
		fi
		older=$2; shift 2 ;;
	requirements|specs|plans|config|ai|findings) dirs+=("$1"); shift ;;
	-h|--help) sed -n '5,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
	*) echo "status: unknown argument '$1'" >&2; exit 2 ;;
	esac
done
[ ${#dirs[@]} -gt 0 ] || dirs=(requirements specs plans config ai findings)

now=$(date +%s)
printf '%-11s %-10s %-30s %s\n' 'last change' 'age (days)' 'status' 'document'
for d in "${dirs[@]}"; do
	for f in "$d"/*.md; do
		[ -e "$f" ] || continue
		[ "$(basename "$f")" = TEMPLATE.md ] && continue

		# Links and code spans reduced to their text: "[`094d99a`](url)"
		# reads as 094d99a.
		meta=$(sed -n '2,6p' "$f" | tr '\n' ' ' | sed -E 's/\[([^]]*)\]\([^)]*\)/\1/g; s/`//g')
		case $d in
		config)   st=$(printf '%s' "$meta" | sed -nE 's/.*\*\*Verified on:\*\* ([^·]*).*/verified \1/p') ;;
		findings) st=$(printf '%s' "$meta" | sed -nE 's/.*\*\*Fixed in:\*\* ([^·]*).*/fixed in \1/p') ;;
		ai)       st=$(printf '%s' "$meta" | sed -nE 's/.*\*\*Status:\*\* ([^.·;:]*).*/\1/p') ;;
		*)        st=$(printf '%s' "$meta" | sed -nE 's/.*\*\*Status:\*\* ([a-z]+( met)?).*/\1/p') ;;
		esac
		st=$(printf '%s' "${st:-?}" | tr -s ' ' | sed 's/ *$//' | cut -c1-30)

		ts=$(git log -1 --format=%ct -- "$f" 2>/dev/null || true)
		if [ -z "$ts" ]; then
			[ -z "$older" ] || continue
			printf '%-11s %-10s %-30s %s\n' new - "$st" "$f"
			continue
		fi
		age=$(( (now - ts) / 86400 ))
		[ -z "$older" ] || [ "$age" -ge "$older" ] || continue
		printf '%-11s %-10s %-30s %s\n' "$(date -d "@$ts" +%F)" "$age" "$st" "$f"
	done
done
