#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BUILD_MODE=${1:-release}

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

if ! docker image inspect resimilar-flutter:3.47.0 >/dev/null 2>&1; then
  printf 'Imagem resimilar-flutter:3.47.0 não encontrada. Prepare primeiro o container Flutter 3.47 do projeto.\n' >&2
  exit 1
fi

docker run --rm \
  -e BUILD_MODE="$BUILD_MODE" \
  -v resimilar-android-sdk-cache:/sdk-cache \
  -v resimilar-android-debug-signing:/root/.android \
  -v resimilar-gradle-cache:/root/.gradle \
  -v resimilar-flutter-pub-cache:/root/.pub-cache \
  -v "$ROOT_DIR:/workspace" \
  -w /workspace \
  resimilar-flutter:3.47.0 \
  sh -lc '
    set -eu
    export ANDROID_SDK_ROOT=/sdk-cache ANDROID_HOME=/sdk-cache
    export GRADLE_OPTS="-Dorg.gradle.daemon=false"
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
    artifact="build/release-artifact/resimilar-teste-santos-${BUILD_MODE}.apk"
    mkdir -p build/release-artifact
    cp "$output" "$artifact"
    sha256sum "$artifact"
    ls -lh "$artifact"
  '
