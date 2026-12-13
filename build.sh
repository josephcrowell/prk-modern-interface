#!/bin/bash
# Exports icons/<package>/<name>.svg to packages/<package>/assets/<name>.png with Inkscape,
# at each SVG's page size. PNGs newer than their SVG are left alone.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

if ! command -v inkscape > /dev/null; then
	echo "FAIL: inkscape must be installed"
	exit 1
fi

actions=""
for svg in icons/*/*.svg; do
	[[ -e "$svg" ]] || continue
	package=$(basename "$(dirname "$svg")")
	name=$(basename "$svg" .svg)
	out="packages/$package/assets/$name.png"
	if [[ ! -d "packages/$package" ]]; then
		echo "FAIL: $svg has no package packages/$package"
		exit 1
	fi
	if [[ -e "$out" && ! "$out" -ot "$svg" ]]; then
		continue
	fi
	mkdir -p "$(dirname "$out")"
	echo "    $package/$name.png"
	actions+="file-open:$svg; export-type:png; export-area-page; export-filename:$out; export-do; file-close;"$'\n'
done

if [[ -n "$actions" ]]; then
	inkscape --shell <<< "$actions" > /dev/null
fi
echo "Icons up to date"
