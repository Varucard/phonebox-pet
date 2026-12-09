#!/bin/sh
# Builds PhoneBoxPet.apk with the Android SDK's own tools (no Gradle). Needs JAVA_HOME (17) and ANDROID_HOME
# with platforms;android-35 and build-tools;35.0.0. The signing key stays out of the repository: KEYSTORE (default
# ~/.phonebox-pet.keystore) and its password in KEYSTORE_PASS or in "$KEYSTORE.pass" (600); a key that is not there yet is made with that password.
# Keep both: an update of the app installs over the old one only when it is signed with the same key.
set -e
BT="$ANDROID_HOME/build-tools/35.0.0"; JAR="$ANDROID_HOME/platforms/android-35/android.jar"
cd "$(dirname "$0")"
KS="${KEYSTORE:-$HOME/.phonebox-pet.keystore}"
# The password may live next to the key, in "$KS.pass" (mode 600), so a later build needs nothing set by hand.
[ -n "$KEYSTORE_PASS" ] || { [ -f "$KS.pass" ] && KEYSTORE_PASS=$(cat "$KS.pass"); }
: "${KEYSTORE_PASS:?set KEYSTORE_PASS to the signing key's password, or put it in $KS.pass}"
export KEYSTORE_PASS
rm -rf build && mkdir -p build/classes build/dex
"$BT/aapt2" compile --dir res -o build/res.zip
"$BT/aapt2" link -I "$JAR" --manifest AndroidManifest.xml -o build/base.apk build/res.zip --java build/gen --auto-add-overlay
javac -nowarn -Xlint:-options -source 8 -target 8 -bootclasspath "$JAR" -classpath "$JAR" -d build/classes $(find src build/gen -name '*.java')
"$BT/d8" --min-api 21 --lib "$JAR" --output build/dex $(find build/classes -name '*.class')
cp build/base.apk build/unsigned.apk && python3 -c "import zipfile; zipfile.ZipFile('build/unsigned.apk','a').write('build/dex/classes.dex','classes.dex')"
"$BT/zipalign" -f 4 build/unsigned.apk build/aligned.apk
[ -f "$KS" ] || keytool -genkeypair -keystore "$KS" -storepass "$KEYSTORE_PASS" -keypass "$KEYSTORE_PASS" -alias pet -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=PhoneBox Pet" >/dev/null 2>&1
"$BT/apksigner" sign --ks "$KS" --ks-pass env:KEYSTORE_PASS --out PhoneBoxPet.apk build/aligned.apk
echo "built $(pwd)/PhoneBoxPet.apk"
