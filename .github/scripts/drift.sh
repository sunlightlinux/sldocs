#!/usr/bin/env bash
# Finds what changed, since a document pinned it, in the files the
# document cites.
#
# Usage: .github/scripts/drift.sh OUTPUT-DIR
# (needs gh(1), logged in or with GH_TOKEN set)
#
# Documents under specs/, requirements/ and config/ cite files of the
# Sunlight repositories at a tag or commit (check-docs.sh enforces the
# pin). The pin keeps the citation true; it also lets the code walk away
# from the document unnoticed. For each cited file this compares the
# pinned version with the branch the project develops on.
#
# Written to OUTPUT-DIR:
#   found.md          what needs no judgement: a cited file that is gone,
#                     a cited heading that no longer exists
#   <document>.txt    for a document with a cited file that changed: the
#                     document, then a diff of each such file (capped).
#                     This is what the model is shown.
# plans/, findings/ and ai/ are left out: a plan describes what is not
# done yet, and a finding is a record of the day it was written.
set -u
cd "$(dirname "$0")/../.."
out=${1:?usage: drift.sh OUTPUT-DIR}
mkdir -p "$out" || exit 1
out=$(cd "$out" && pwd)
org=sunlightlinux
MAX_DIFF_BYTES=${MAX_DIFF_BYTES:-10000}
MAX_DOC_DIFF_BYTES=${MAX_DOC_DIFF_BYTES:-60000}
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
: > "$out/found.md"

# The branch a project's files are developed on. slpkgs keeps its
# packages and the build tool on next (Void's tree); main there holds
# documentation and CI.
branch_of() {
	case $1:$2 in
	slpkgs:srcpkgs/*|slpkgs:common/*|slpkgs:etc/*) echo next ;;
	slpkgs:xbps-src|slpkgs:Manual.md) echo next ;;
	*) echo main ;;
	esac
}

# A file that only grows or is rewritten per release says nothing about
# a statement made from it earlier.
skip_diff() {
	case $1 in CHANGELOG.md|TODO.md|*/CHANGELOG.md) return 0 ;; esac
	return 1
}

anchors() {
	awk '/^[[:space:]]*```/{c=!c; next} !c && /^#+ /' "$1" |
		sed -E 's/^#+ +//; s/ +#*$//' | tr '[:upper:]' '[:lower:]' |
		sed -E 's/[^a-z0-9 _-]//g; s/ /-/g'
}

# fetch REPO REF PATH FILE: the file's content; prints the status code.
fetch() {
	local code delay
	for delay in 0 5 15; do
		sleep "$delay"
		code=$(gh api -i "repos/$org/$1/contents/$3?ref=$2" \
			-H 'Accept: application/vnd.github.raw' 2>/dev/null | tee "$tmp/raw" | awk 'NR==1{print $2}')
		case $code in 200|404) break ;; esac
	done
	awk 'b{print; next} /^\r?$/{b=1}' "$tmp/raw" > "$4"
	echo "${code:-none}"
}

errors=0
for doc in specs/*.md requirements/*.md config/*.md; do
	[ -e "$doc" ] || continue
	[ "$(basename "$doc")" = TEMPLATE.md ] && continue
	grep -oE 'https://github\.com/'$org'/[A-Za-z0-9_.-]+/blob/[^) >`"]+' "$doc" |
		sed -E 's|^https://github\.com/'$org'/([^/]+)/blob/([^/]+)/|\1 \2 |' | sort -u > "$tmp/links"
	[ -s "$tmp/links" ] || continue
	: > "$tmp/changes"
	seen=" "
	while read -r repo ref rest; do
		path=${rest%%#*}
		case $rest in *'#'*) frag=${rest#*#} ;; *) frag= ;; esac
		branch=$(branch_of "$repo" "$path")
		key=$(printf '%s' "$repo/$ref/$path" | sha256sum | cut -c1-16)
		if [ ! -e "$tmp/$key.code" ]; then
			fetch "$repo" "$ref" "$path" "$tmp/$key.old" > "$tmp/$key.oldcode"
			fetch "$repo" "$branch" "$path" "$tmp/$key.new" > "$tmp/$key.code"
		fi
		oldcode=$(cat "$tmp/$key.oldcode"); code=$(cat "$tmp/$key.code")
		if [ "$oldcode" != 200 ]; then
			# check-docs.sh --external reports a pin that does not exist.
			[ "$oldcode" = 404 ] || { echo "drift: $doc: $repo/$path at $ref not read ($oldcode)" >&2; errors=1; }
			continue
		fi
		case $code in
		200) ;;
		404) case $seen in *" $key "*) ;; *)
				echo "- \`$doc\` cites \`$repo/$path\` (at \`$ref\`), which is gone from \`$branch\`." >> "$out/found.md" ;;
			esac
			seen="$seen$key "; continue ;;
		*) echo "drift: $doc: $repo/$path on $branch not read ($code)" >&2; errors=1; continue ;;
		esac
		# A heading the document links to, by anchor.
		case $frag in ''|L[0-9]*) ;; *)
			case $path in *.md)
				if anchors "$tmp/$key.old" | grep -qxF -- "$frag" &&
					! anchors "$tmp/$key.new" | grep -qxF -- "$frag"; then
					echo "- \`$doc\` cites the heading \`#$frag\` of \`$repo/$path\` (at \`$ref\`); \`$branch\` has no such heading." >> "$out/found.md"
				fi ;;
			esac ;;
		esac
		case $seen in *" $key "*) continue ;; esac
		seen="$seen$key "
		cmp -s "$tmp/$key.old" "$tmp/$key.new" && continue
		skip_diff "$path" && continue
		{
			echo
			echo "===== CHANGED: $repo/$path, from $ref to $branch ====="
			diff -U1 --label "$ref" --label "$branch" "$tmp/$key.old" "$tmp/$key.new" > "$tmp/diff"
			head -c "$MAX_DIFF_BYTES" "$tmp/diff"
			[ "$(wc -c < "$tmp/diff")" -le "$MAX_DIFF_BYTES" ] ||
				printf '\n(the diff continues; %s of %s bytes shown)\n' "$MAX_DIFF_BYTES" "$(wc -c < "$tmp/diff")"
		} >> "$tmp/changes"
	done < "$tmp/links"
	[ -s "$tmp/changes" ] || continue
	{
		echo "===== THE DOCUMENT: $doc ====="
		cat "$doc"
		head -c "$MAX_DOC_DIFF_BYTES" "$tmp/changes"
		[ "$(wc -c < "$tmp/changes")" -le "$MAX_DOC_DIFF_BYTES" ] ||
			printf '\n(more changed files follow and are not shown)\n'
	} > "$out/$(printf '%s' "${doc%.md}" | tr / -).txt"
done
ls "$out" | sed 's/^/drift: /'
exit $errors
