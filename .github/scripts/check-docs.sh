#!/usr/bin/env bash
# Checks what can be checked in a repository with no build.
#
# Usage: .github/scripts/check-docs.sh [--external]
#
# Without arguments it runs offline: every document follows its
# directory's TEMPLATE.md (the opening metadata line, the status
# vocabulary, every section heading), relative links resolve, links to
# Sunlight repositories are pinned to a tag or commit, and there are no
# typographic quotes. With --external it also fetches every
# github.com/sunlightlinux link, which proves a pinned tag, commit or
# path exists on GitHub and not only in somebody's checkout. It does
# not prove a commit is reachable from a branch or tag: GitHub serves a
# commit orphaned by a rebase until it is garbage-collected. Check that
# with `git branch -r --contains` / `git tag --contains` in the code
# repository before citing a commit.
#
# It cannot check that a claim is true. That is still the reader's job.

set -u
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

	# Every section the template asks for, under the same heading.
	while IFS= read -r h; do
		grep -qxF "$h" "$f" || err "$f" "missing section '$h' (from $d/TEMPLATE.md)"
	done < <(grep '^## ' "$d/TEMPLATE.md")
done

# --- Links and characters, in every Markdown file --------------------------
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

	# Relative links resolve. Fenced code is skipped.
	awk '/^[[:space:]]*```/{c=!c; next} !c' "$f" |
		grep -oE '\]\([^)]+\)' | sed -E 's/^\]\(//; s/\)$//; s/[[:space:]]+".*"$//' |
		while IFS= read -r l; do
			case $l in http://*|https://*|mailto:*|\#*) continue ;; esac
			p=${l%%#*}
			[ -e "$dir/$p" ] || echo "$f: broken relative link '$l'"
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
if [ "${1:-}" = --external ]; then
	grep -ohE 'https://github\.com/sunlightlinux/[^) >`"]+' "${all[@]}" |
		sed 's/#.*//' | sort -u |
		while IFS= read -r u; do
			code=$(curl -s -o /dev/null -w '%{http_code}' -L --retry 3 --retry-delay 2 "$u")
			[ "$code" = 200 ] || echo "unreachable ($code): $u"
		done > /tmp/check-docs-ext.$$
	if [ -s /tmp/check-docs-ext.$$ ]; then cat /tmp/check-docs-ext.$$; fail=1; fi
	rm -f /tmp/check-docs-ext.$$
fi

[ $fail = 0 ] && echo "check-docs: all checks passed"
exit $fail
