#!/usr/bin/env bash
# Compares every package on the Sunlight mirror with its template on
# slpkgs, and each one that lags with Void's repository: the measurement
# behind requirements/slpkgs-mirror-not-behind-next.md, as a command.
#
# Usage: .github/scripts/mirror-lag.sh SLPKGS-CHECKOUT [REF]
#   REF defaults to "next" (the branch the packages are developed on).
#
# Needs git, xbps-query and xbps-uhelper (a Void or Sunlight machine),
# and network access to both repositories. Reads only; writes nothing
# but its output. Environment:
#   MIRROR  the Sunlight repository (default below)
#   VOID    Void's repository (default below)
#   ARCH    passed to xbps as XBPS_ARCH (default: the host's)
#
# Output: one line per lagging package,
#   LAG <name> <mirror version> <template version> <Void version|-> <void-newer|void-not-newer>
# then a summary. Exit status 0 when nothing lags, 1 when something
# does, 2 on a usage or tool error.
set -u
export LC_ALL=C
MIRROR=${MIRROR:-https://repo-default.ionutnechita.ro/current}
VOID=${VOID:-https://repo-default.voidlinux.org/current}
[ -n "${ARCH:-}" ] && export XBPS_ARCH=$ARCH

repo=${1:-}
ref=${2:-next}
if [ -z "$repo" ] || [ ! -d "$repo" ]; then
	echo "usage: mirror-lag.sh SLPKGS-CHECKOUT [REF]" >&2
	exit 2
fi
for tool in git xbps-query xbps-uhelper; do
	command -v "$tool" >/dev/null || { echo "mirror-lag: $tool not found" >&2; exit 2; }
done
commit=$(git -C "$repo" rev-parse --verify -q "$ref^{commit}") ||
	{ echo "mirror-lag: $ref is not a commit in $repo" >&2; exit 2; }

tmp=$(mktemp -d) || exit 2
trap 'rm -rf "$tmp"' EXIT

# -i: only the repository named, never the host's configured ones.
xbps-query -M -i -R --repository="$MIRROR" -s '' 2>/dev/null |
	awk '{print $2}' > "$tmp/mirror"
[ -s "$tmp/mirror" ] || { echo "mirror-lag: could not list $MIRROR" >&2; exit 2; }

# The srcpkgs tree: mode and object per name. A subpackage is a
# symbolic link to its source package's directory ("git/" for git-netrc).
git -C "$repo" ls-tree "$commit" srcpkgs/ |
	awk -F'\t' '{split($1, m, " "); sub("^srcpkgs/", "", $2); print $2, m[1], m[3]}' > "$tmp/tree"

template_of() { # NAME -> prints the source package's name, or nothing
	local name=$1 mode obj
	for _ in 1 2 3 4; do
		read -r mode obj < <(awk -v n="$name" '$1 == n {print $2, $3; exit}' "$tmp/tree")
		[ -n "${mode:-}" ] || return 0
		if [ "$mode" = 120000 ]; then
			name=$(git -C "$repo" cat-file -p "$obj")
			name=${name%/}
			mode=
			continue
		fi
		echo "$name"
		return 0
	done
}

same=0 lag=0 ahead=0 missing=0 unparsed=0 voidnewer=0
while read -r pkgver; do
	name=${pkgver%-*}
	version=${pkgver##*-}
	src=$(template_of "$name")
	if [ -z "$src" ]; then missing=$((missing + 1)); continue; fi
	tpl=$(git -C "$repo" show "$commit:srcpkgs/$src/template" 2>/dev/null)
	tv=$(printf '%s\n' "$tpl" | sed -n 's/^version=\([^[:space:]#]*\).*/\1/p' | head -n1 | tr -d "\"'")
	tr=$(printf '%s\n' "$tpl" | sed -n 's/^revision=\([0-9]*\).*/\1/p' | head -n1)
	case $tv in ''|*'$'*) unparsed=$((unparsed + 1)); continue ;; esac
	[ -n "$tr" ] || { unparsed=$((unparsed + 1)); continue; }
	if [ "$version" = "${tv}_$tr" ]; then same=$((same + 1)); continue; fi
	xbps-uhelper cmpver "$version" "${tv}_$tr"
	case $? in
	1) ahead=$((ahead + 1)); echo "AHEAD $name $version ${tv}_$tr"; continue ;;
	255) ;;
	*) unparsed=$((unparsed + 1)); continue ;;
	esac
	lag=$((lag + 1))
	vv=$(xbps-query -M -i -R --repository="$VOID" -p pkgver "$name" 2>/dev/null)
	vv=${vv##*-}
	verdict=void-not-newer
	if [ -n "$vv" ]; then
		xbps-uhelper cmpver "$version" "$vv"
		[ $? = 255 ] && { verdict=void-newer; voidnewer=$((voidnewer + 1)); }
	fi
	echo "LAG $name $version ${tv}_$tr ${vv:--} $verdict"
done < "$tmp/mirror"

total=$(wc -l < "$tmp/mirror")
echo "mirror-lag: $MIRROR against slpkgs $ref ($(git -C "$repo" rev-parse --short=11 "$commit")):"
echo "mirror-lag:   $total packages; $same same as the template; $lag older ($voidnewer of them older than Void's); $ahead newer; $missing with no template; $unparsed not compared"
[ "$lag" = 0 ]
