#!/usr/bin/env bash
# @file rename.sh
# @author Xein
# @date 28 Nov 2026
# @brief Renames the template to your extension, then deletes both rename scripts
#
# usage: ./scripts/rename.sh <id> <namespace> "<Name>" ["Author"]
#   id         unique extension id, e.g. com.yourname.weather
#   namespace  C++ namespace and Lua table, e.g. weather (also gives WEATHER_API)
#   Name       display name, e.g. "Weather"; its letters and digits name the C# extension class (WeatherExtension)

set -euo pipefail

if [ $# -lt 3 ]; then
	echo "usage: $0 <id> <namespace> \"<Name>\" [\"Author\"]" >&2
	exit 1
fi
id="$1"
ns="$2"
name="$3"
author="${4:-}"

[[ "$id" =~ ^[a-z0-9._-]+$ ]] || { echo "'$id' is not a valid id: lowercase letters, digits, '.', '_' and '-'" >&2; exit 1; }
[[ "$ns" =~ ^[a-z][a-z0-9_]*$ ]] || { echo "'$ns' is not a valid namespace: a lowercase identifier" >&2; exit 1; }
[ "$ns" != "example" ] || { echo "choose a different namespace than 'example'" >&2; exit 1; }

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
[ -d src/example ] || { echo "src/example not found, the template was already renamed" >&2; exit 1; }

macro="$(echo "$ns" | tr '[:lower:]' '[:upper:]')_API"
# C# identifier from the display name: letters and digits only, first letter upper case
pascal="$(echo "$name" | tr -cd '[:alnum:]')"
pascal="$(echo "${pascal:0:1}" | tr '[:lower:]' '[:upper:]')${pascal:1}"
[[ "$pascal" =~ ^[A-Za-z] ]] || { echo "'$name' needs to start with a letter" >&2; exit 1; }

mv src/example "src/$ns"
for f in "src/$ns"/example*; do
	[ -e "$f" ] && mv "$f" "src/$ns/${ns}${f##*/example}"
done

mv example.toast "$ns.toast"

# the editor extension, if it's still there
if [ -d editor ]; then
	[ -e editor/example.editor.csproj ] && mv editor/example.editor.csproj "editor/$ns.editor.csproj"
	[ -e editor/ExampleExtension.cs ] && mv editor/ExampleExtension.cs "editor/${pascal}Extension.cs"
	while IFS= read -r -d '' file; do
		sed -i.bak \
			-e "s/editor\.Example/editor.$pascal/g" \
			-e "s/ExampleExtension/${pascal}Extension/g" \
			-e "s/example\.editor/$ns.editor/g" \
			-e "s/example_/${ns}_/g" \
			-e "s/AddSettingsPanel(\"example\"/AddSettingsPanel(\"$ns\"/g" \
			-e "s/\"example\./\"$ns./g" \
			"$file"
		[ -n "$author" ] && sed -i.bak -e "s/Alexey/$author/g" "$file"
		rm -f "$file.bak"
	done < <(find editor -type f \( -name '*.cs' -o -name '*.csproj' -o -name '*.axaml' \) -print0)
fi

while IFS= read -r -d '' file; do
	sed -i.bak \
		-e "s/EXAMPLE_API/$macro/g" \
		-e "s/ExampleExtension/${pascal}Extension/g" \
		-e "s/example_extension/${ns}_extension/g" \
		-e "s/(example\.\*)/($ns.*)/g" \
		-e "s/namespace example/namespace $ns/g" \
		-e "s/example::/$ns::/g" \
		-e "s/\"example\.hpp\"/\"$ns.hpp\"/g" \
		-e "s/Group<\"example\">/Group<\"$ns\">/g" \
		-e "s|core://Example/|core://$name/|g" \
		"$file"
	[ -n "$author" ] && sed -i.bak -e "s/Alexey/$author/g" "$file"
	rm -f "$file.bak"
done < <(find src assets "$ns.toast" xmake.lua -type f -print0)

sed -i.bak \
	-e "s/^name = \".*\"/name = \"$name\"/" \
	-e "s/^id = \".*\"/id = \"$id\"/" \
	-e "s/^namespace = \".*\"/namespace = \"$ns\"/" \
	"$ns.toast"
[ -n "$author" ] && sed -i.bak -e "s/^author = \".*\"/author = \"$author\"/" "$ns.toast"
rm -f "$ns.toast.bak"

rm -f scripts/rename.ps1 "$0"
rmdir scripts 2>/dev/null || true
echo "Renamed to $name ($id), namespace $ns, export macro $macro, editor extension ${pascal}Extension"
