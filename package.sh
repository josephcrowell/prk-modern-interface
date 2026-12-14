#!/bin/bash
# Builds the release zip: every folder under packages/ as its own top-level folder, with the
# icons exported by build.sh. Usage: ./package.sh [output-dir]  (default: dist)
# Refuses a dirty tree, mismatched versions, missing requirements and an existing zip, since a
# published version cannot be replaced.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
out_dir="${1:-dist}"

for tool in zip xmllint git; do
	if ! command -v "$tool" > /dev/null; then
		echo "FAIL: $tool must be installed"
		exit 1
	fi
done

if [[ -n "$(git status --porcelain -- packages icons build.sh)" ]]; then
	echo "FAIL: commit or remove the changes under packages/ and icons/ first"
	git status --short -- packages icons build.sh
	exit 1
fi

./build.sh

version=""
for manifest in packages/*/package.xml; do
	xmllint --noout "$manifest"
	package=$(basename "$(dirname "$manifest")")
	id=$(xmllint --xpath 'string(/Package/@id)' "$manifest")
	v=$(xmllint --xpath 'string(/Package/@version)' "$manifest")
	api=$(xmllint --xpath 'string(/Package/@apiVersion)' "$manifest")
	if [[ "$id" != "$package" ]]; then
		echo "FAIL: $manifest has id \"$id\", not its folder name"
		exit 1
	fi
	if [[ -z "$v" || -z "$api" ]]; then
		echo "FAIL: $manifest needs both version and apiVersion"
		exit 1
	fi
	version="${version:-$v}"
	if [[ "$v" != "$version" ]]; then
		echo "FAIL: $manifest has version $v, others have $version"
		exit 1
	fi
	for required in $(xmllint --xpath '/Package/Requires/@package' "$manifest" 2> /dev/null |
		grep -o '"[^"]*"' | tr -d '"'); do
		if [[ ! -f "packages/$required/package.xml" ]]; then
			echo "FAIL: $manifest requires $required, which is not under packages/"
			exit 1
		fi
	done
done

for xml in packages/*/*.xml; do
	xmllint --noout "$xml"
done

zip_path="$out_dir/prk-modern-interface-$version.zip"
if [[ -e "$zip_path" ]]; then
	echo "FAIL: $zip_path already exists; a published version cannot be replaced"
	exit 1
fi
mkdir -p "$out_dir"
zip_path="$(cd "$out_dir" && pwd)/$(basename "$zip_path")"

# Tracked files plus the PNGs build.sh exported, so stray local files never ship.
{
	git ls-files -- packages
	for svg in icons/*/*.svg; do
		png="packages/$(basename "$(dirname "$svg")")/assets/$(basename "$svg" .svg).png"
		[[ -f "$png" ]] || { echo "FAIL: $png was not exported" >&2; exit 1; }
		echo "$png"
	done
} | sort -u | cut -d/ -f2- > "$zip_path.list"

(cd packages && zip -X -q "$zip_path" -@ < "$zip_path.list")
rm "$zip_path.list"
echo "Wrote $zip_path"
