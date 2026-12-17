#!/usr/bin/env bash
# Builds the Android app (APK) from index.html. Runs on GitHub Actions.
set -euo pipefail
cd "$(dirname "$0")"
RUN="${RUN_NUMBER:-1}"
rm -rf www android
mkdir -p www
# web app: the game page without the web-only service worker
sed '/serviceWorker/d' ../index.html > www/index.html
cp ../icon-192.png ../icon-512.png ../manifest.webmanifest www/
npm install --no-audit --no-fund
cp node_modules/mqtt/dist/mqtt.min.js www/
npx cap add android
npx cap sync android
# app icons
for d in android/app/src/main/res/mipmap-*; do
  [ -f "$d/ic_launcher.png" ] && cp ../icon-512.png "$d/ic_launcher.png"
  [ -f "$d/ic_launcher_round.png" ] && cp ../icon-512.png "$d/ic_launcher_round.png"
  [ -f "$d/ic_launcher_foreground.png" ] && cp ../icon-512.png "$d/ic_launcher_foreground.png"
done
rm -rf android/app/src/main/res/mipmap-anydpi-v26
for f in android/app/src/main/res/drawable*/splash.png; do cp splash.png "$f"; done
# version and signing (one fixed key, so each new version installs over the old one)
G=android/app/build.gradle
sed -i "s/versionCode 1$/versionCode ${RUN}/; s/versionName \"1.0\"/versionName \"1.${RUN}\"/" "$G"
cat >> "$G" <<'GRADLE'

android {
    signingConfigs {
        mm {
            storeFile file('../../release.keystore')
            storePassword 'mmgame2026'
            keyAlias 'mohamedmanar'
            keyPassword 'mmgame2026'
        }
    }
    buildTypes {
        release {
            signingConfig signingConfigs.mm
            minifyEnabled false
        }
    }
}
GRADLE
cd android
./gradlew --no-daemon assembleRelease
cp app/build/outputs/apk/release/app-release.apk ../mohamed-manar.apk
