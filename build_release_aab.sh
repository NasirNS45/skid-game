#!/usr/bin/env bash
# Export a signed Android App Bundle for Google Play.
# Put the upload keystore outside the repo and pass it through the environment:
#   RELEASE_KEYSTORE=/path/to/upload.keystore
#   RELEASE_KEYSTORE_USER=upload
#   RELEASE_KEYSTORE_PASSWORD=...
# Usage:
#   ./build_release_aab.sh
#   ./build_release_aab.sh build/skid-release.aab

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

GODOT="${GODOT:-/usr/local/bin/godot-export}"
PRESET="Android Release"
OUT="build/skid-release.aab"

while [[ $# -gt 0 ]]; do
	case "$1" in
		-h|--help)
			echo "Usage: $0 [output.aab]"
			exit 0
			;;
		*)
			OUT="$1"
			shift
			;;
	esac
done

if [[ ! -x "$GODOT" ]]; then
	echo "Godot editor binary not found: $GODOT" >&2
	exit 1
fi

if [[ ! -f "$ROOT/export_presets.cfg" ]]; then
	echo "Missing export_presets.cfg." >&2
	exit 1
fi

if [[ -z "${RELEASE_KEYSTORE:-}" ]]; then
	echo "Set RELEASE_KEYSTORE to the upload keystore path (outside this repo)." >&2
	exit 1
fi
if [[ ! -f "$RELEASE_KEYSTORE" ]]; then
	echo "Release keystore not found: $RELEASE_KEYSTORE" >&2
	exit 1
fi
if [[ -z "${RELEASE_KEYSTORE_USER:-}" || -z "${RELEASE_KEYSTORE_PASSWORD:-}" ]]; then
	echo "Set RELEASE_KEYSTORE_USER and RELEASE_KEYSTORE_PASSWORD." >&2
	exit 1
fi

if [[ ! -d "$ROOT/android/build" ]]; then
	echo "Install the Android Gradle build template from Godot: Project > Install Android Build Template." >&2
	exit 1
fi

VERSION="$("$GODOT" --version | head -n 1 | tr -d '\r')"
TEMPLATE_VERSION="${VERSION%%.official*}"
TEMPLATE_DIR="${HOME}/.local/share/godot/export_templates/${TEMPLATE_VERSION}"
if [[ ! -f "${TEMPLATE_DIR}/android_release.apk" && ! -f "${TEMPLATE_DIR}/android_source.zip" ]]; then
	echo "Android export templates missing in ${TEMPLATE_DIR}" >&2
	exit 1
fi

SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-${HOME}/android-sdk}}"
if [[ ! -d "$SDK" ]]; then
	echo "Android SDK not found at $SDK" >&2
	exit 1
fi

JAVA="${JAVA_HOME:-/usr/lib/jvm/java-17-openjdk-amd64}"
if [[ ! -x "${JAVA}/bin/java" ]]; then
	echo "Java 17 not found at ${JAVA}/bin/java" >&2
	exit 1
fi

mkdir -p "$(dirname "$OUT")"
touch "$(dirname "$OUT")/.gdignore"

echo "Exporting release AAB with preset '${PRESET}'"
echo "  Godot: ${VERSION}"
echo "  Output: ${ROOT}/${OUT}"

export GODOT_ANDROID_KEYSTORE_RELEASE="${RELEASE_KEYSTORE}"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${RELEASE_KEYSTORE_USER}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${RELEASE_KEYSTORE_PASSWORD}"

"$GODOT" --headless --path "$ROOT" --export-release "$PRESET" "$OUT"

if [[ ! -f "$OUT" ]]; then
	echo "Export finished without writing ${OUT}" >&2
	exit 1
fi

echo "Release AAB ready: ${ROOT}/${OUT}"
echo "Confirm targetSdkVersion 36 in Play Console or Android Studio App Bundle Analyzer before production."
