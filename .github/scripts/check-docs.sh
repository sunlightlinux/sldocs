#!/usr/bin/env bash
# Checks what can be checked in a repository with no build.
#
# Usage: .github/scripts/check-docs.sh [--external]
# (--external needs gh(1), logged in or with GH_TOKEN set)
#
# Without arguments it runs offline: every document follows its
# directory's TEMPLATE.md (the opening metadata line, the status
# vocabulary, every section heading), README.md links every document and
# its per-project count of findings matches findings/, relative links
# resolve and a link to a heading names one that exists, links to
# Sunlight repositories are pinned to a tag or commit,
# and there are no typographic quotes. With --external it also fetches every
# github.com/sunlightlinux link, which proves a pinned tag, commit or
# path exists on GitHub and not only in somebody's checkout. It does
# not prove a commit is reachable from a branch or tag: GitHub serves a
# commit orphaned by a rebase until it is garbage-collected. Check that
# with `git branch -r --contains` / `git tag --contains` in the code
# repository before citing a commit.
#
# It cannot check that a claim is true. That is still the reader's job.

set -u
# The typographic-quote check below matches code points with grep -P;
# in the C locale grep rejects that pattern (exit 2) and the check
# passed without having looked, as it did on the Jenkins agents.
export LC_ALL=C.UTF-8
cd "$(dirname "$0")/../.."

fail=0
err() { printf '%s: %s\n' "$1" "$2"; fail=1; }

dirs="requirements specs plans config ai findings"

docs() {
	for d in $dirs; do
		for f in "$d"/*.md; do
			[ -e "$f" ] || continue
			[ "$(basename "$f")" = TEMPLATE.md ] && continue
			printf '%s\n' "$f"
		done
	done
}

# --- Each document follows its template -----------------------------------
for f in $(docs); do
	d=${f%%/*}
	head -1 "$f" | grep -q '^# ' || err "$f" "first line is not a '# ' title"

	# The metadata line the template puts under the title.
	meta=$(sed -n '2,6p' "$f" | tr '\n' ' ')
	case $d in
	requirements)
		echo "$meta" | grep -qE '\*\*Status:\*\* (met|partially met|not met|abandoned)\b' ||
			err "$f" "no '**Status:** met|partially met|not met|abandoned' under the title" ;;
	specs)
		echo "$meta" | grep -qE '\*\*Status:\*\* (implemented|partial|proposed|superseded)\b' ||
			err "$f" "no '**Status:** implemented|partial|proposed|superseded' under the title" ;;
	plans)
		echo "$meta" | grep -qE '\*\*Status:\*\* (active|done|abandoned)\b' ||
			err "$f" "no '**Status:** active|done|abandoned' under the title"
		echo "$meta" | grep -q '\*\*Horizon:\*\*' || err "$f" "no '**Horizon:**' under the title" ;;
	config)
		echo "$meta" | grep -q '\*\*Applies to:\*\*' || err "$f" "no '**Applies to:**' under the title"
		echo "$meta" | grep -q '\*\*Verified on:\*\*' || err "$f" "no '**Verified on:**' under the title" ;;
	findings)
		echo "$meta" | grep -q '\*\*Found:\*\*' || err "$f" "no '**Found:**' under the title"
		echo "$meta" | grep -q '\*\*Fixed in:\*\*' || err "$f" "no '**Fixed in:**' under the title" ;;
	ai)
		echo "$meta" | grep -q '\*\*Status:\*\*' || err "$f" "no '**Status:**' under the title" ;;
	esac

	# A metadata line copied from the template still offers its choices
	# ("active | done | abandoned") or holds a "<placeholder>"; the
	# vocabulary check above would take the first choice for an answer.
	echo "$meta" | grep -qE '\*\*Status:\*\* [a-z ]+ \| [a-z]' &&
		err "$f" "the status under the title still lists the template's choices; keep the one that is true"
	echo "$meta" | grep -qE '<[a-z][^>]*>' &&
		err "$f" "the metadata under the title still holds a <placeholder> from the template"

	# Every section the template asks for, under the same heading.
	while IFS= read -r h; do
		grep -qxF "$h" "$f" || err "$f" "missing section '$h' (from $d/TEMPLATE.md)"
	done < <(grep '^## ' "$d/TEMPLATE.md")
done

# --- The README indexes every document ---------------------------------------
# README.md is how a reader finds a document; one it does not link is
# found only by somebody who already knows its name. The Index counts
# findings per project ("[10 findings](#findings)") by hand, so the count
# is checked against the files.
for f in $(docs); do
	grep -qF "]($f)" README.md || err README.md "does not link $f (add it to the Index)"
done
grep -oE '^\| \*\*[a-z0-9-]+\*\* \|.*\[[0-9]+ findings?\]\(#findings\)' README.md |
	sed -E 's/^\| \*\*([a-z0-9-]+)\*\* \|.*\[([0-9]+) findings?\]\(#findings\).*/\1 \2/' |
	while read -r project n; do
		have=$(find findings -maxdepth 1 -name "$project-*.md" | wc -l)
		[ "$have" = "$n" ] || echo "README.md: the Index says $n findings for $project; findings/ has $have"
	done > /tmp/check-docs-index.$$
if [ -s /tmp/check-docs-index.$$ ]; then cat /tmp/check-docs-index.$$; fail=1; fi
rm -f /tmp/check-docs-index.$$

# --- Links and characters, in every Markdown file --------------------------

# The anchors GitHub gives the headings of a Markdown file: the heading's
# text lower-cased, every character that is not a letter, digit, space,
# hyphen or underscore dropped, each space made a hyphen (runs are not
# collapsed: "a -- b" is "a----b"), and "-1", "-2" added to repeats.
# Headings in fenced code are not headings. Explicit <a id="..."> and
# <a name="..."> anchors count too.
anchors() {
	awk '/^[[:space:]]*```/{c=!c; next} !c && /^#{1,6} /' "$1" |
		sed -E 's/^#+ +//; s/ +#* *$//' |
		sed -E 's/\[([^]]*)\]\([^)]*\)/\1/g' |
		tr '[:upper:]' '[:lower:]' |
		sed -E 's/[^[:alnum:] _-]//g; s/ /-/g' |
		awk '{ n = seen[$0]++; print (n ? $0 "-" n : $0) }'
	grep -oE '<a (id|name)="[^"]+"' "$1" | sed -E 's/.*="([^"]+)"/\1/'
}
# find, not git ls-files: the check must not depend on how the tree was
# checked out (repo(1) leaves a .git file pointing elsewhere), and a
# command that fails here must not leave an empty list that passes.
mapfile -t all < <(find . -name '*.md' -not -path './.git/*' -not -path './.repo/*' | sed 's|^\./||' | sort)
[ "${#all[@]}" -gt 0 ] || { echo "check-docs: no Markdown files found" >&2; exit 2; }
[ -n "$(docs)" ] || { echo "check-docs: no documents found under $dirs" >&2; exit 2; }
for f in "${all[@]}"; do
	dir=$(dirname "$f")

	# Typographic quotes slip in from editors and linters; keep ASCII.
	if grep -nP '[\x{2018}\x{2019}\x{201C}\x{201D}]' "$f" >/dev/null; then
		err "$f" "typographic quote on line(s) $(grep -nP '[\x{2018}\x{2019}\x{201C}\x{201D}]' "$f" | cut -d: -f1 | tr '\n' ' ')"
	fi

	# Relative links resolve, and a link to a heading (`file.md#heading`,
	# or `#heading` in the same file) names a heading that exists there.
	# Fenced code is skipped.
	awk '/^[[:space:]]*```/{c=!c; next} !c' "$f" |
		grep -oE '\]\([^)]+\)' | sed -E 's/^\]\(//; s/\)$//; s/[[:space:]]+".*"$//' |
		while IFS= read -r l; do
			case $l in http://*|https://*|mailto:*) continue ;; esac
			p=${l%%#*}
			if [ -n "$p" ] && [ ! -e "$dir/$p" ]; then
				echo "$f: broken relative link '$l'"; continue
			fi
			case $l in *'#'*) ;; *) continue ;; esac
			t=$f; [ -z "$p" ] || t=$dir/$p
			case $t in *.md) ;; *) continue ;; esac
			[ -f "$t" ] || continue
			anchors "$t" | grep -qxF -- "${l#*#}" ||
				echo "$f: link '$l' names no heading of ${t#./}"
		done
	# Reference-style definitions too.
	grep -oE '^\[[^]]+\]: [^ ]+' "$f" | sed -E 's/^\[[^]]+\]: //' |
		while IFS= read -r l; do
			case $l in http://*|https://*|mailto:*|\#*) continue ;; esac
			[ -e "$dir/${l%%#*}" ] || echo "$f: broken relative link '$l'"
		done
done > /tmp/check-docs-links.$$
if [ -s /tmp/check-docs-links.$$ ]; then cat /tmp/check-docs-links.$$; fail=1; fi
rm -f /tmp/check-docs-links.$$

# A fact cited from a moving branch changes under the reader. Documents
# under the six directories pin links to Sunlight repositories; README,
# CONTRIBUTING and the like may point at a repository's front page.
for f in $(docs); do
	grep -noE 'https://github\.com/sunlightlinux/[A-Za-z0-9_.-]+/(blob|tree)/[^/)#]+' "$f" |
		while IFS=: read -r n u; do
			ref=${u##*/}
			if ! echo "$ref" | grep -qE '^([0-9a-f]{7,40}|v?[0-9][0-9A-Za-z.+-]*)$'; then
				echo "$f:$n: link not pinned to a tag or commit: $u"
			fi
		done
done > /tmp/check-docs-pin.$$
if [ -s /tmp/check-docs-pin.$$ ]; then cat /tmp/check-docs-pin.$$; fail=1; fi
rm -f /tmp/check-docs-pin.$$

# --- Optional: the pinned links exist on GitHub ----------------------------
# Asked through the REST API with a token, not by fetching the HTML
# page: github.com throttles anonymous page fetches from Actions runners
# and answers 503 for files that exist (run 46491046374, eight 503s on
# 2026-11-30, every one of them 200 from a desk). The API answers 404
# or 422 for what is really missing; anything else is retried, and if
# it still fails it is reported as "not checked", not as missing.
api_path() {
	local rest=${1#https://github.com/sunlightlinux/}
	local repo=${rest%%/*} kind ref path
	[ "$repo" = "$rest" ] && { echo "repos/sunlightlinux/$repo"; return; }
	rest=${rest#*/}
	kind=${rest%%/*}; rest=${rest#*/}
	ref=${rest%%/*}; path=${rest#"$ref"}; path=${path#/}
	case $kind in
	commit) echo "repos/sunlightlinux/$repo/commits/$ref" ;;
	# A workflow page or its status badge (README badges): ask for the
	# workflow by file name, dropping /badge.svg and any ?query.
	actions)
		[ "$ref" = workflows ] || return 1
		path=${path%%\?*}; path=${path%/badge.svg}
		[ -n "$path" ] || return 1
		echo "repos/sunlightlinux/$repo/actions/workflows/$path" ;;
	blob|tree)
		if [ -n "$path" ]; then echo "repos/sunlightlinux/$repo/contents/$path?ref=$ref"
		else echo "repos/sunlightlinux/$repo/commits/$ref"; fi ;;
	*) return 1 ;;
	esac
}

if [ "${1:-}" = --external ]; then
	command -v gh >/dev/null || { echo "check-docs: --external needs gh(1)" >&2; exit 2; }
	gh auth status >/dev/null 2>&1 || [ -n "${GH_TOKEN:-}" ] ||
		{ echo "check-docs: --external needs gh logged in or GH_TOKEN" >&2; exit 2; }
	grep -ohE 'https://github\.com/sunlightlinux/[^) >`"]+' "${all[@]}" |
		sed 's/#.*//; s|/$||' | sort -u |
		while IFS= read -r u; do
			a=$(api_path "$u") || { echo "unknown link shape: $u"; continue; }
			code=
			for delay in 0 5 15 30; do
				sleep "$delay"
				code=$(gh api -i "$a" 2>/dev/null | awk 'NR==1{print $2}')
				case $code in 200|404|422) break ;; esac
			done
			case $code in
			200) ;;
			404|422) echo "missing ($code): $u" ;;
			*) echo "not checked (${code:-no answer}): $u" ;;
			esac
		done > /tmp/check-docs-ext.$$
	if [ -s /tmp/check-docs-ext.$$ ]; then cat /tmp/check-docs-ext.$$; fail=1; fi
	rm -f /tmp/check-docs-ext.$$
fi

[ $fail = 0 ] && echo "check-docs: all checks passed"
exit $fail
