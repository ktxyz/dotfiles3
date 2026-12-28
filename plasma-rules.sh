#!/bin/sh
# Plasma: dark title bar for Ghostty only, no icon in title bars of all windows.
# Keeps other window rules. Safe to run again.
set -eu

id=ghostty-titlebar
set_key() { kwriteconfig6 --file kwinrulesrc --group "$1" --key "$2" "$3"; }

rules=$(kreadconfig6 --file kwinrulesrc --group General --key rules)
case ",$rules," in
*",$id,"*) ;;
*) rules=${rules:+$rules,}$id ;;
esac
set_key General rules "$rules"
set_key General count "$(printf '%s\n' "$rules" | tr ',' '\n' | wc -l)"

set_key $id Description 'Ghostty: dark title bar'
set_key $id wmclass com.mitchellh.ghostty
set_key $id wmclassmatch 1      # exact match
set_key $id decocolor Vesper    # home/.local/share/color-schemes
set_key $id decocolorrule 2     # force

# Default is MS: menu (the icon) and 'on all desktops'. Drop the menu.
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft S

# Tell a running Plasma; nothing to do elsewhere.
busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure 2>/dev/null || true
