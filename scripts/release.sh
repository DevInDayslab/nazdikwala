#!/usr/bin/env bash
# Builds a production release.  Usage: scripts/release.sh <customer|vendor> <ios|android>
set -euo pipefail

API_URL="${API_URL:-https://backend-production-55e64.up.railway.app}"
app="${1:-}" platform="${2:-}"
case "$app" in customer | vendor) ;; *) echo "app must be customer or vendor" >&2; exit 2 ;; esac
case "$platform" in ios | android) ;; *) echo "platform must be ios or android" >&2; exit 2 ;; esac

root="$(cd "$(dirname "$0")/.." && pwd)"
dir="$root/apps/$app-app"
cd "$dir"

# Files that are not in git but that a release cannot do without.
need() { [ -s "$1" ] || { echo "Missing $dir/$1" >&2; exit 1; }; }
need assets/config/msg91.json
if [ "$platform" = android ]; then
  need android/key.properties
  need android/app/flutter-app-release.keystore
fi

# device.json is bundled and overrides --dart-define, and a developer's copy can
# pin the location or point at a laptop. Build with a production one, then put
# the original back.
config=assets/config/device.json
backup="$(mktemp)"
had_config=0
if [ -f "$config" ]; then cp "$config" "$backup"; had_config=1; fi
restore() {
  if [ "$had_config" = 1 ]; then cp "$backup" "$config"; else rm -f "$config"; fi
  rm -f "$backup"
}
trap restore EXIT
printf '{\n  "API_BASE_URL": "%s",\n  "USE_API": true\n}\n' "$API_URL" >"$config"

version="$(sed -n 's/^version: *//p' pubspec.yaml)"
defines=(--dart-define=API_BASE_URL="$API_URL" --dart-define=USE_API=true --dart-define=USE_DEV_OTP=false)
out="$root/dist"
mkdir -p "$out"
flutter pub get

if [ "$platform" = ios ]; then
  rm -rf build/ios/ipa
  flutter build ipa --release --export-method app-store "${defines[@]}"
  # flutter exits 0 even when only the archive succeeded, so check for the file.
  ipa="$(find build/ios/ipa -name '*.ipa' 2>/dev/null | head -1)"
  [ -n "$ipa" ] || { echo "Archive built but no IPA was exported; check signing in Xcode." >&2; exit 1; }
  cp "$ipa" "$out/gloxal-$app-$version.ipa"
  echo "IPA: $out/gloxal-$app-$version.ipa"
else
  flutter build appbundle --release "${defines[@]}"
  cp build/app/outputs/bundle/release/app-release.aab "$out/gloxal-$app-$version.aab"
  echo "AAB: $out/gloxal-$app-$version.aab"
fi
