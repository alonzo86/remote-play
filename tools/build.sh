#!/bin/sh
# Build and run helper (macOS and Linux; the Android and iOS parts need the SDK, JDK 17 and the export templates). Usage: tools/build.sh <run-tv|run-controller|test|apk|aab|install>
set -eu
cd "$(dirname "$0")/.."
# shellcheck source=tools/env.sh
. tools/env.sh

# Run and test need the imported-asset cache (.godot/, not in git). Without it fonts and images fail to load.
import_assets() { "$GODOT" --headless --path . --import >/dev/null 2>&1 || true; }

case "${1:-}" in
	run-tv)         import_assets;
		# caffeinate (macOS only) stops App Nap from throttling the window
		if command -v caffeinate >/dev/null 2>&1; then exec caffeinate -dis "$GODOT" --path . -- --role=tv; fi
		exec "$GODOT" --path . -- --role=tv ;;
	run-controller) import_assets; exec "$GODOT" --path . -- --role=controller --join=127.0.0.1 ;;
	test)           GODOT="$GODOT" exec tests/run_all.sh ;;
	apk)
		mkdir -p build
		"$GODOT" --headless --path . --export-debug tv build/sababi-tv.apk
		"$GODOT" --headless --path . --export-debug controller build/sababi-controller.apk
		ls -l build/*.apk ;;
	aab)
		# Store bundles (issue #289). The upload keystore is never in the repo (docs/EXPORT.md, "Keys"). The path and the alias have
		# defaults; a value set in the environment wins. The password is never stored: it is asked for when it is not set.
		: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:=$HOME/.certs/sababi/sababi-upload.keystore}"
		: "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:=sababi-upload}"
		[ -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ] \
			|| { echo "No upload keystore at $GODOT_ANDROID_KEYSTORE_RELEASE_PATH. Set GODOT_ANDROID_KEYSTORE_RELEASE_PATH (docs/EXPORT.md \"Keys\")." >&2; exit 1; }
		echo "Upload keystore: $GODOT_ANDROID_KEYSTORE_RELEASE_PATH (alias $GODOT_ANDROID_KEYSTORE_RELEASE_USER)" >&2
		if [ -z "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}" ] && [ -t 0 ]; then
			printf 'Keystore password: ' >&2
			# Echo comes back however the script ends at the prompt, also on a signal.
			trap 'stty echo' EXIT
			trap 'exit 129' HUP
			trap 'exit 130' INT
			trap 'exit 131' QUIT
			trap 'exit 143' TERM
			stty -echo
			IFS= read -r GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD || true
			stty echo
			trap - EXIT HUP INT QUIT TERM
			echo >&2
		fi
		[ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}" ] \
			|| { echo "Set GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD (the password of the upload keystore)." >&2; exit 1; }
		export GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
		mkdir -p build
		"$GODOT" --headless --path . --export-release tv-release build/sababi-tv.aab
		"$GODOT" --headless --path . --export-release controller-release build/sababi-controller.aab
		ls -l build/*.aab ;;
	install)
		adb install -r build/sababi-controller.apk
		[ -n "${TV_IP:-}" ] && adb connect "$TV_IP:5555" && adb -s "$TV_IP:5555" install -r build/sababi-tv.apk ;;
	*) echo "Usage: $0 run-tv|run-controller|test|apk|aab|install (TV_IP=x.x.x.x to also install the TV app)" >&2; exit 1 ;;
esac
