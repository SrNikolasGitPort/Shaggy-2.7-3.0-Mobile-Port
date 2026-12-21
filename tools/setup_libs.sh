#!/usr/bin/env bash
set -e

haxelib setup "$HOME/haxelib"

while read -r name version; do
  haxelib install "$name" "$version" --quiet --skip-dependencies
done <<'LIBS'
hxcpp 4.3.2
lime 8.1.2
openfl 9.3.3
flixel 4.11.0
flixel-addons 2.11.0
flixel-ui 2.4.0
hscript 2.5.0
hxvlc 1.9.2
LIBS
