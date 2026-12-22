#!/usr/bin/env bash
# Makes the two builds for itch.io, checks them and packs them:
#   bash tools/release.sh
# puts very-ominous-individual-web-<version>.zip and -windows-<version>.zip in
# build/release/<version>/. The version is config/version in project.godot.
#
#   bash tools/release.sh --check
# makes both again with the tests inside (never to upload: build/release/check/), and
# plays the Windows one from the menu to the ending. For the browser one:
#   node tools/serve.js build/release/check/web
# and the page's console ends in "IN BUILD ok".
#
# It works on a copy in build/release/work, so the editor may be open. It writes only in
# build/, and uploads nothing. The first run takes some minutes.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() {
	echo "RELEASE FAILED: $*" >&2
	exit 1
}
trap 'echo "RELEASE FAILED at line $LINENO of tools/release.sh" >&2' ERR

GODOT="${GODOT:-/g/SteamLibrary/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe}"
[ -x "$GODOT" ] || fail "no Godot at $GODOT (set GODOT)"
POWERSHELL=$(command -v pwsh || command -v powershell) || fail "no PowerShell, which makes the zips"
MODE="${1:-}"
[ -z "$MODE" ] || [ "$MODE" = "--check" ] || fail "what is $MODE?"

NAME="Very Ominous InDividual"
FILE="very-ominous-individual"
VERSION=$(tr -d '\r' < project.godot | sed -n 's|^config/version="\(.*\)"$|\1|p')
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "config/version is \"$VERSION\""

mkdir -p build/release/logs
: > build/.gdignore
RELEASE=$(cd build/release && (pwd -W 2>/dev/null || pwd))
WORK="$RELEASE/work"
OUT="$RELEASE/$VERSION"
LOGS="$RELEASE/logs"
if [ "$MODE" = "--check" ]; then
	WORK="$RELEASE/work-check"
	OUT="$RELEASE/check"
fi

# A fresh copy of the project; only what Godot has imported stays from the last time.
# With the tests in it, it starts from what the release's copy has imported.
echo "== $NAME $VERSION, from $(git log -1 --format='%h %s')"
[ -z "$(git status --porcelain)" ] || echo "!! with changes that are not committed"
mkdir -p "$WORK"
if [ "$MODE" = "--check" ] && [ ! -d "$WORK/.godot" ] && [ -d "$RELEASE/work/.godot" ]; then
	cp -R "$RELEASE/work/.godot" "$WORK/.godot"
fi
find "${WORK:?}" -mindepth 1 -maxdepth 1 ! -name .godot -exec rm -rf {} +
git ls-files -coz --exclude-standard | while IFS= read -r -d '' path; do
	[ ! -f "$path" ] || printf '%s\0' "$path"
done | tar -cf - --null -T - | tar -xf - -C "$(cd "$WORK" && pwd)"

if [ "$MODE" = "--check" ]; then
	sed -i 's/exclude_filter="tests\/\*, /exclude_filter="/; s/ addons\/wimi_test\/\*,//' "$WORK/export_presets.cfg"
	sed -i 's/^Stats="\*res:\/\/stats.gd"/&\nInBuild="*res:\/\/tests\/in_build.gd"/' "$WORK/project.godot"
	grep -q '^InBuild=' "$WORK/project.godot" || fail "the check is not in"
	timeout 900 "$GODOT" --headless --path "$WORK" --log-file "$LOGS/import.log" --import > "$LOGS/import.out" 2>&1 || fail "the import: $LOGS/import.log"
else
	echo "== the checks on what is exported"
	(cd "$WORK" && GODOT="$GODOT" bash addons/wimi_test/run_tests.sh --test=res://tests/export_test.gd) > "$LOGS/checks.out" 2>&1 \
		|| { tail -30 "$LOGS/checks.out"; fail "the checks"; }
fi

rm -rf "${OUT:?}/web" "${OUT:?}/windows"
mkdir -p "$OUT/web" "$OUT/windows"

# export_build <preset> <file>
export_build() {
	echo "== $1"
	local log="$LOGS/export-${1// /-}.log"
	timeout 900 "$GODOT" --headless --path "$WORK" --log-file "$log" --export-release "$1" "$2" > "$log.out" 2>&1 || fail "$1: $log"
	if grep -E "ERROR:|WARNING:" "$log.out"; then fail "$1: $log"; fi
	[ -s "$2" ] || fail "$1 made no $2"
}

# Reads a pack back: none of what stays out is in it.
check_pack() {
	timeout 120 "$GODOT" --headless --path "$WORK" --log-file "$LOGS/pack.log" --script res://addons/wimi_release/pack_files.gd -- "$1" \
		--forbid "*/tests/*" "res://tools/*" "*wimi_test*" "*wimi_release*" "*wimi_l10n*" "*.psd" "*.flac" "*.m4a" "*.md" "*debug_room*" \
		> "$LOGS/pack.out" 2>&1 || { grep PACK "$LOGS/pack.out" || true; fail "what is in $1"; }
	timeout 120 "$GODOT" --headless --path "$WORK" --log-file "$LOGS/pack.log" --script res://addons/wimi_release/pack_files.gd -- "$1" \
		> "$LOGS/pack-list.out" 2>&1 || fail "$1 can't be read"
	grep -q "Fonts/OFL.txt" "$LOGS/pack-list.out" || fail "$1 lacks the licence of the letters"
	echo "   $(grep -c '^PACK ' "$LOGS/pack-list.out") files, $(du -m "$1" | cut -f1) MB"
}

export_build "Web" "$OUT/web/index.html"
export_build "Windows Desktop" "$OUT/windows/$NAME.exe"

if [ "$MODE" = "--check" ]; then
	# Every frame is one tick, in the browser too.
	sed -i 's/"args":\[\]/"args":["--fixed-fps","60"]/' "$OUT/web/index.html"
	grep -q 'fixed-fps' "$OUT/web/index.html" || fail "the page takes no arguments"
	echo "== playing the Windows build, menu to ending"
	# With a new folder for what it saves: never the player's.
	SAVES="$RELEASE/saves/$(date +%Y%m%d-%H%M%S)"
	mkdir -p "$SAVES"
	APPDATA="$SAVES" LOCALAPPDATA="$SAVES" timeout -k 10 240 "$OUT/windows/$NAME.exe" --audio-driver Dummy --fixed-fps 60 \
		--log-file "$LOGS/in-build.log" > "$LOGS/in-build.out" 2>&1 || { tail -20 "$LOGS/in-build.log"; fail "the run: $LOGS/in-build.log"; }
	[ -n "$(find "$SAVES" -type f -print -quit)" ] || fail "it saved somewhere else"
	if grep -q "SCRIPT ERROR" "$LOGS/in-build.log"; then fail "script errors: $LOGS/in-build.log"; fi
	grep "IN BUILD ok" "$LOGS/in-build.log" || fail "it didn't reach the ending: $LOGS/in-build.log"
	exit 0
fi

check_pack "$OUT/web/index.pck"
check_pack "$OUT/windows/$NAME.exe"
SAYS=$("$POWERSHELL" -NoProfile -Command "(Get-Item -LiteralPath '$OUT/windows/$NAME.exe').VersionInfo.FileVersion" | tr -d '\r')
[[ "$SAYS" == "$VERSION" || "$SAYS" == "$VERSION.0" ]] || fail "the exe says it is version \"$SAYS\", not $VERSION"

# pack <folder> <zip>: with what is in the folder at the root of the zip.
pack() {
	"$POWERSHELL" -NoProfile -Command "\$ErrorActionPreference = 'Stop'; Compress-Archive -Path '$1/*' -DestinationPath '$2' -CompressionLevel Optimal -Force"
	unzip -tq "$2" > /dev/null || fail "$2 is broken"
}
pack "$OUT/web" "$OUT/$FILE-web-$VERSION.zip"
pack "$OUT/windows" "$OUT/$FILE-windows-$VERSION.zip"
unzip -Z1 "$OUT/$FILE-web-$VERSION.zip" | grep -qx "index.html" || fail "itch.io wants index.html at the root of the zip"

echo "== done"
du -m "$OUT"/*.zip
