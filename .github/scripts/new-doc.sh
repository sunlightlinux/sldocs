#!/usr/bin/env bash
# Starts a document from its directory's template.
#
# Usage: .github/scripts/new-doc.sh <directory> <name> "<title>"
#   directory  requirements | specs | plans | config | ai | findings
#   name       the file name without .md: lower case, digits and hyphens,
#              named for the topic, project first (slinit-..., slpam-...,
#              distribution-...), never a date or a ticket number
#   title      the first line of the document, without the '# '
#
# It copies <directory>/TEMPLATE.md to <directory>/<name>.md with the
# title filled in, and stops there. Everything else in the template is
# still a placeholder, on purpose: the status, the sections and the
# evidence are what the author has to establish, and a script that
# guessed them would produce exactly the document that reads as finished
# while nothing in it was checked.
#
# check-docs.sh fails until the new document is linked from README.md
# and its placeholders are replaced; the script says so when it is done.

set -eu
cd "$(dirname "$0")/../.."

usage() { sed -n '3,9p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
[ $# = 3 ] || usage
dir=$1 name=$2 title=$3

case $dir in
requirements|specs|plans|config|ai|findings) ;;
*) echo "new-doc: no directory '$dir'" >&2; usage ;;
esac
printf '%s' "$name" | grep -qE '^[a-z0-9]+(-[a-z0-9]+)+$' ||
	{ echo "new-doc: '$name' is not a name of lower-case words joined by hyphens" >&2; exit 2; }
printf '%s' "$name" | grep -qE '(^|-)(19|20)[0-9]{2}(-|$)' &&
	{ echo "new-doc: '$name' looks like it holds a year; name the topic, not the date" >&2; exit 2; }
if [ -z "$title" ] || [ "${title#\# }" != "$title" ]; then
	echo "new-doc: give the title, without '# '" >&2; exit 2
fi

out=$dir/$name.md
[ ! -e "$out" ] || { echo "new-doc: $out exists" >&2; exit 1; }

{
	printf '# %s\n' "$title"
	tail -n +2 "$dir/TEMPLATE.md"
} > "$out"

echo "new-doc: wrote $out from $dir/TEMPLATE.md"
echo "Still to do before .github/scripts/check-docs.sh passes:"
echo "  - replace the metadata line under the title (status and the rest) with what is true"
echo "  - fill every section; keep each heading as the template has it"
echo "  - link $out from README.md (the Index, or the list of findings)"
