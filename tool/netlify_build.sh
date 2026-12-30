#!/usr/bin/env bash
set -euo pipefail

if [ -z "${APP_CHECK_RECAPTCHA_SITE_KEY:-}" ]; then
  echo "APP_CHECK_RECAPTCHA_SITE_KEY is required for the production App Check provider."
  exit 1
fi

if ! command -v flutter >/dev/null 2>&1; then
  flutter_home="${FLUTTER_HOME:-$HOME/flutter}"
  if [ ! -x "$flutter_home/bin/flutter" ]; then
    git clone https://github.com/flutter/flutter.git \
      --depth 1 \
      --branch 3.50.1 \
      "$flutter_home"
  fi
  export PATH="$flutter_home/bin:$PATH"
fi

flutter config --enable-web --no-analytics
flutter pub get
flutter build web --release \
  --dart-define="APP_CHECK_RECAPTCHA_SITE_KEY=${APP_CHECK_RECAPTCHA_SITE_KEY}"
