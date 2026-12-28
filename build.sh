#!/bin/zsh
# Build both Mac utilities as universal, signed .app bundles and DMGs.
#   ./build.sh            ad-hoc sign (for testing)
#   SIGN_ID="Developer ID Application: NAME (TEAMID)" ./build.sh   real signing
set -e
here="${0:A:h}"
dist="${here}/dist"
mkdir -p "${dist}"

build_one() {
  local name="$1" src="$2" exe="$3" bundle_id="$4" plist_extra="$5" dmgname="${6:-$1}"
  local app="${dist}/${name}.app"
  echo "── ${name}"
  rm -rf "${app}"
  mkdir -p "${app}/Contents/MacOS" "${app}/Contents/Resources"
  cp "${here}/${src%%/*}/AppIcon.icns" "${app}/Contents/Resources/AppIcon.icns"

  local arm_bin="/tmp/${name}-arm64" x86_bin="/tmp/${name}-x86_64"
  rm -f "${arm_bin}" "${x86_bin}"
  # top-level code has to live in a file called main.swift when compiling several files
  local sdir="/tmp/${name}-src"
  mkdir -p "${sdir}"
  cp "${here}/${src}" "${sdir}/main.swift"
  cp "${here}/shared/Licence.swift" "${sdir}/Licence.swift"
  swiftc -O -swift-version 5 -target arm64-apple-macosx13.0 -o "${arm_bin}" "${sdir}/main.swift" "${sdir}/Licence.swift" \
      -framework AppKit -framework ApplicationServices -framework Carbon -framework AVFoundation
  if swiftc -O -swift-version 5 -target x86_64-apple-macosx13.0 -o "${x86_bin}" "${sdir}/main.swift" "${sdir}/Licence.swift" \
      -framework AppKit -framework ApplicationServices -framework Carbon -framework AVFoundation; then
    lipo -create "${arm_bin}" "${x86_bin}" -output "${app}/Contents/MacOS/${exe}"
  else
    echo "   (x86_64 slice failed — building arm64 only)"
    cp "${arm_bin}" "${app}/Contents/MacOS/${exe}"
  fi
  lipo -info "${app}/Contents/MacOS/${exe}"

  cat > "${app}/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>            <string>${name}</string>
    <key>CFBundleDisplayName</key>     <string>${name}</string>
    <key>CFBundleIdentifier</key>      <string>${bundle_id}</string>
    <key>CFBundleExecutable</key>      <string>${exe}</string>
    <key>CFBundlePackageType</key>     <string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key>         <string>1</string>
    <key>CFBundleIconFile</key>        <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>  <string>13.0</string>
    <key>LSUIElement</key>             <true/>
    <key>NSHighResolutionCapable</key> <true/>
    <key>NSHumanReadableCopyright</key><string>© 2026 KineticStore Engine. All rights reserved.</string>
${plist_extra}
</dict>
</plist>
PLIST

  if [[ -n "${SIGN_ID}" ]]; then
    codesign --force --options runtime --timestamp --sign "${SIGN_ID}" --identifier "${bundle_id}" "${app}"
  else
    codesign --force --sign - --identifier "${bundle_id}" "${app}"
  fi
  codesign --verify --strict "${app}" && echo "   signed: ${app}"

  local stage="${dist}/.stage-${name}"
  rm -rf "${stage}"; mkdir -p "${stage}"
  cp -R "${app}" "${stage}/"
  ln -s /Applications "${stage}/Applications"
  cp "${here}/${src%%/*}/READ ME.txt" "${stage}/Read me.txt" 2>/dev/null || true
  local dmg="${dist}/${dmgname}-1.0.dmg"
  rm -f "${dmg}"
  hdiutil create -volname "${name} 1.0" -srcfolder "${stage}" -ov -format UDZO "${dmg}" >/dev/null
  rm -rf "${stage}"
  echo "   dmg: ${dmg}"
}

BUY_BASE="${BUY_BASE:-https://kineticstore-apps.vercel.app}"
build_one "Snapfold" "snapfold/src/Snapfold.swift" "Snapfold" "com.hendrikexec.snapfold" "    <key>BuyURL</key><string>${BUY_BASE}/snapfold.html</string>"
build_one "Perch"    "perch/src/Perch.swift"       "Perch"    "com.hendrikexec.perch"    "    <key>BuyURL</key><string>${BUY_BASE}/perch.html</string>"
build_one "Above All Else" "aboveall/src/AboveAllElse.swift" "AboveAllElse" "com.hendrikexec.aboveallelse" "    <key>BuyURL</key><string>${BUY_BASE}/above-all-else.html</string>
    <key>NSCalendarsFullAccessUsageDescription</key><string>Above All Else shows today's meetings from your Calendar on the sticky.</string>
    <key>NSCalendarsUsageDescription</key><string>Above All Else shows today's meetings from your Calendar on the sticky.</string>
    <key>NSRemindersFullAccessUsageDescription</key><string>Above All Else shows your Reminders on the sticky.</string>
    <key>NSRemindersUsageDescription</key><string>Above All Else shows your Reminders on the sticky.</string>" "AboveAllElse"
ls -la "${dist}"
