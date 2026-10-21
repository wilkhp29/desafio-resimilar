#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BUILD_MODE=${1:-release}
FLUTTER_VERSION=3.47.7
FLUTTER_IMAGE=resimilar-flutter:3.47.0

case "$BUILD_MODE" in
  debug|release) ;;
  *)
    printf 'Uso: %s [debug|release]\n' "$0" >&2
    exit 2
    ;;
esac

if [ ! -f "$ROOT_DIR/.env" ] || ! awk -F= '
  $1 == "CANDIDATE_KEY" && length(substr($0, index($0, "=") + 1)) > 0 { found = 1 }
  END { exit !found }
' "$ROOT_DIR/.env"; then
  printf 'Configure CANDIDATE_KEY em %s/.env (arquivo ignorado pelo Git).\n' "$ROOT_DIR" >&2
  exit 1
fi

if ! docker image inspect "$FLUTTER_IMAGE" >/dev/null 2>&1; then
  printf 'Imagem %s não encontrada. Prepare primeiro a imagem-base do container Flutter.\n' "$FLUTTER_IMAGE" >&2
  exit 1
fi

docker run --rm \
  -e BUILD_MODE="$BUILD_MODE" \
  -e FLUTTER_VERSION="$FLUTTER_VERSION" \
  -v resimilar-flutter-3.47.7-cache:/sdks/flutter/bin/cache \
  -v resimilar-android-sdk-cache:/sdk-cache \
  -v resimilar-android-debug-signing:/root/.android \
  -v resimilar-gradle-cache:/root/.gradle \
  -v resimilar-flutter-pub-cache:/root/.pub-cache \
  -v "$ROOT_DIR:/workspace" \
  -w /workspace \
  "$FLUTTER_IMAGE" \
  sh -lc '
    set -eu
    export ANDROID_SDK_ROOT=/sdk-cache ANDROID_HOME=/sdk-cache
    export GRADLE_OPTS="-Dorg.gradle.daemon=false"
    flutter_root=$(CDPATH= cd -- "$(dirname "$(command -v flutter)")/.." && pwd)
    git -C "$flutter_root" fetch --depth 1 origin tag "$FLUTTER_VERSION"
    git -C "$flutter_root" checkout --detach "$FLUTTER_VERSION"
    rm -f "$flutter_root/bin/cache/flutter.version.json"
    flutter_version_output=$(flutter --version)
    printf "%s\n" "$flutter_version_output"
    flutter_version_line=$(printf "%s\n" "$flutter_version_output" | awk "/^Flutter [0-9]/ { print; exit }")
    case "$flutter_version_line" in
      "Flutter $FLUTTER_VERSION "*) ;;
      *) printf "Versão Flutter incorreta: %s\n" "$flutter_version_line" >&2; exit 1 ;;
    esac
    flutter pub get --enforce-lockfile
    flutter config --android-sdk /sdk-cache >/dev/null
    build_flutter_apk() {
      flutter build apk "$@" --no-pub \
        --dart-define-from-file=.env \
        --dart-define=API_BASE_URL=https://216.238.107.65 \
        --dart-define=STORE_URL=https://play.google.com/store/apps/details?id=com.resimilar.app
    }
    if [ "$BUILD_MODE" = debug ]; then
      build_flutter_apk --debug --target-platform=android-x64
    else
      build_flutter_apk --release
    fi
    output="build/app/outputs/flutter-apk/app-${BUILD_MODE}.apk"
    if [ "$BUILD_MODE" = release ]; then
      artifact="build/release-artifact/resimilar-teste-santos.apk"
    else
      artifact="build/release-artifact/resimilar-teste-santos-debug.apk"
    fi
    mkdir -p build/release-artifact
    cp "$output" "$artifact"
    sha256sum "$artifact"
    ls -lh "$artifact"
  '
