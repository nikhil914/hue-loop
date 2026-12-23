#!/usr/bin/env bash
# Checks a Google Play bundle before upload: signature, package, version, SDK, permissions
# and 16 KB alignment. Fails on the first thing that Play or the store answers would not accept.
# Usage: tools/check_aab.sh <file.aab>
# ALLOW_TEST_KEY=1 accepts a throwaway key, for tools/build_release.sh in check mode.
# Needs java, python3 and bundletool. Set BUNDLETOOL to its jar, or it is downloaded.
set -euo pipefail
aab=$(realpath "$1")
cd "$(dirname "$0")/.."
VERSION=1.18.3
jar=${BUNDLETOOL:-build/bundletool-$VERSION.jar}
if [ ! -f "$jar" ]; then
  mkdir -p "$(dirname "$jar")"
  curl -fsSL -o "$jar" "https://github.com/google/bundletool/releases/download/$VERSION/bundletool-all-$VERSION.jar"
fi
fail() { echo "FAIL: $1" >&2; exit 1; }
same() { [ "$2" = "$3" ] || fail "$1 is '$2', expected '$3'"; echo "ok: $1 $2"; }
dump() { java -jar "$jar" dump "$@" --bundle="$aab"; }
value() { dump manifest --xpath "$1" | tr -d '\r'; }

signed=$(LC_ALL=C jarsigner -verify "$aab")
grep -q "jar verified" <<< "$signed" || fail "not signed"
cert=$(LC_ALL=C keytool -printcert -jarfile "$aab")
if [ "${ALLOW_TEST_KEY:-}" != 1 ] && grep -qE "CN=(Android Debug|Export check)" <<< "$cert"; then fail "signed with a test key"; fi
echo "ok: signed, $(grep -m1 'SHA256:' <<< "$cert" | xargs)"

version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
IFS=. read -r major minor patch <<< "$version"
same package "$(value /manifest/@package)" "${EXPECT_PACKAGE:-com.redbrickdev.hueloop}"
same "version name" "$(value /manifest/@android:versionName)" "$version"
same "version code" "$(value /manifest/@android:versionCode)" "$((major * 10000 + minor * 100 + patch))"
same "target SDK" "$(value /manifest/uses-sdk/@android:targetSdkVersion)" 36
same permissions "$(value /manifest/uses-permission/@android:name | sort -u | paste -sd' ')" android.permission.VIBRATE
same allowBackup "$(value /manifest/application/@android:allowBackup)" false
[ "$(value /manifest/application/@android:debuggable)" != true ] || fail "debuggable"
grep -q PAGE_ALIGNMENT_16K <<< "$(dump config)" || fail "bundle does not ask for 16 KB alignment"

python3 -I - "$aab" <<'PY'
import struct
import sys
import zipfile

bad = 0
z = zipfile.ZipFile(sys.argv[1])
for name in z.namelist():
    if not name.endswith(".so") or "64" not in name.split("/")[-2]:
        continue
    head = z.open(name).read(65536)
    start, = struct.unpack_from("<Q", head, 32)
    size, count = struct.unpack_from("<HH", head, 54)
    for i in range(count):
        kind, = struct.unpack_from("<I", head, start + i * size)
        align, = struct.unpack_from("<Q", head, start + i * size + 48)
        if kind == 1 and align < 16384:
            print("FAIL: %s is aligned to %d" % (name, align))
            bad = 1
print("ok: 64-bit libraries aligned to 16 KB" if not bad else "")
sys.exit(bad)
PY
if [ "${ALLOW_TEST_KEY:-}" = 1 ]; then echo "Checks passed (test key, not for upload)"; else echo "$aab is ready to upload"; fi
