#!/usr/bin/env bash
# Build a debug-signed APK with the Godot Android preset.
# Debug signing comes from the Godot editor settings, not from this script.
# Usage:
#   ./build_debug_apk.sh
#   ./build_debug_apk.sh --install
#   ./build_debug_apk.sh --install build/skid-debug.apk

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

GODOT="${GODOT:-/usr/local/bin/godot-export}"
PRESET="Android Debug"
OUT="build/skid-debug.apk"
INSTALL=0

while [[ $# -gt 0 ]]; do
	case "$1" in
		--install)
			INSTALL=1
			shift
			;;
		-h|--help)
			echo "Usage: $0 [--install] [output.apk]"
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
	echo "Set GODOT to the editor binary (not an export template)." >&2
	exit 1
fi

if [[ ! -f "$ROOT/export_presets.cfg" ]]; then
	echo "Missing export_presets.cfg. The Android preset has to exist before export." >&2
	exit 1
fi

VERSION="$("$GODOT" --version | head -n 1 | tr -d '\r')"
TEMPLATE_VERSION="${VERSION%%.official*}"
TEMPLATE_DIR="${HOME}/.local/share/godot/export_templates/${TEMPLATE_VERSION}"
if [[ ! -f "${TEMPLATE_DIR}/android_debug.apk" ]]; then
	echo "Android debug export template is missing:" >&2
	echo "  ${TEMPLATE_DIR}/android_debug.apk" >&2
	echo "Install the ${TEMPLATE_VERSION} templates from Editor > Manage Export Templates." >&2
	exit 1
fi

SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-${HOME}/android-sdk}}"
if [[ ! -d "$SDK" ]]; then
	echo "Android SDK not found at $SDK" >&2
	echo "Point ANDROID_SDK_ROOT at the SDK, and match Godot's export/android/android_sdk_path." >&2
	exit 1
fi

JAVA="${JAVA_HOME:-/usr/lib/jvm/java-17-openjdk-amd64}"
if [[ ! -x "${JAVA}/bin/java" ]]; then
	echo "Java 17 not found at ${JAVA}/bin/java" >&2
	echo "Godot's Android export expects the JDK in export/android/java_sdk_path." >&2
	exit 1
fi

mkdir -p "$(dirname "$OUT")"
# Keep Godot from importing the APK back into the project.
touch "$(dirname "$OUT")/.gdignore"

echo "Exporting debug APK with preset '${PRESET}'"
echo "  Godot: ${VERSION}"
echo "  Output: ${ROOT}/${OUT}"

"$GODOT" --headless --path "$ROOT" --export-debug "$PRESET" "$OUT"

if [[ ! -f "$OUT" ]]; then
	echo "Export finished without writing ${OUT}" >&2
	exit 1
fi

echo "Debug APK ready: ${ROOT}/${OUT}"

if [[ "$INSTALL" -eq 0 ]]; then
	echo "Install on a device with USB debugging:"
	echo "  ./build_debug_apk.sh --install"
	exit 0
fi

ADB="${SDK}/platform-tools/adb"
if [[ ! -x "$ADB" ]]; then
	echo "adb not found at ${ADB}" >&2
	exit 1
fi

DEVICES="$("$ADB" devices | awk 'NR > 1 && $2 == "device" { print $1 }')"
if [[ -z "$DEVICES" ]]; then
	echo "No Android device in 'device' state. Enable USB debugging and accept the prompt." >&2
	"$ADB" devices
	exit 1
fi

"$ADB" install -r "$OUT"
echo "Installed on: ${DEVICES}"
