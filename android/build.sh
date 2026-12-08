#!/bin/sh
# Builds PhoneBoxPet.apk with the Android SDK's own tools (no Gradle). Needs JAVA_HOME (17) and ANDROID_HOME
# with platforms;android-35 and build-tools;35.0.0. The key is kept out of the repository: KEYSTORE, default ~/.phonebox-pet.keystore.
set -e
cd "$(dirname "$0")"
BT="$ANDROID_HOME/build-tools/35.0.0"; JAR="$ANDROID_HOME/platforms/android-35/android.jar"
KS="${KEYSTORE:-$HOME/.phonebox-pet.keystore}"
rm -rf build && mkdir -p build/classes build/dex
"$BT/aapt2" compile --dir res -o build/res.zip
"$BT/aapt2" link -I "$JAR" --manifest AndroidManifest.xml -o build/base.apk build/res.zip --java build/gen --auto-add-overlay
javac -source 8 -target 8 -bootclasspath "$JAR" -classpath "$JAR" -d build/classes $(find src build/gen -name '*.java') 2>&1 | grep -v 'bootstrap\|source value 8\|target value 8\|To suppress' || true
"$BT/d8" --min-api 21 --lib "$JAR" --output build/dex $(find build/classes -name '*.class')
cp build/base.apk build/unsigned.apk && python3 -c "import zipfile; zipfile.ZipFile('build/unsigned.apk','a').write('build/dex/classes.dex','classes.dex')"
"$BT/zipalign" -f 4 build/unsigned.apk build/aligned.apk
[ -f "$KS" ] || keytool -genkeypair -keystore "$KS" -storepass phoneboxpet -keypass phoneboxpet -alias pet -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=PhoneBox Pet" >/dev/null 2>&1
"$BT/apksigner" sign --ks "$KS" --ks-pass pass:phoneboxpet --out PhoneBoxPet.apk build/aligned.apk
echo "built $(pwd)/PhoneBoxPet.apk"
