#!/bin/zsh
# Sign Snapfold and Perch with a Developer ID Application certificate and
# notarize them with Apple, then rebuild the DMGs.
#
#   APPLE_ID=you@example.com TEAM_ID=XXXXXXXXXX APP_PASSWORD=abcd-efgh-ijkl-mnop ./notarize.sh
#
# - APPLE_ID       your Apple ID (the one enrolled in the Developer Program)
# - TEAM_ID        the 10-character Team ID from developer.apple.com > Membership
# - APP_PASSWORD   an app-specific password from appleid.apple.com
#                  (Sign-In and Security > App-Specific Passwords)
# - SIGN_ID        optional, defaults to the Developer ID Application identity
#                  found in the login keychain
set -e
here="${0:A:h}"
dist="${here}/dist"
: "${APPLE_ID:?set APPLE_ID}"
: "${TEAM_ID:?set TEAM_ID}"
: "${APP_PASSWORD:?set APP_PASSWORD}"

if [[ -z "${SIGN_ID}" ]]; then
  SIGN_ID=$(security find-identity -v -p codesigning | grep "Developer ID Application" | head -1 | sed -E 's/.*"(.*)"/\1/')
fi
[[ -n "${SIGN_ID}" ]] || { echo "No Developer ID Application identity in the keychain. Import the certificate first."; exit 1; }
echo "Signing identity: ${SIGN_ID}"

notarize() {  # path
  echo "   notarizing $(basename "$1")…"
  xcrun notarytool submit "$1" --apple-id "${APPLE_ID}" --team-id "${TEAM_ID}" --password "${APP_PASSWORD}" --wait
}

for name in Snapfold Perch; do
  app="${dist}/${name}.app"
  dmg="${dist}/${name}-1.0.dmg"
  echo "── ${name}"
  [[ -d "${app}" ]] || { echo "missing ${app} — run ./build.sh first"; exit 1; }
  codesign --force --options runtime --timestamp --sign "${SIGN_ID}" --identifier "com.hendrikexec.$(echo ${name:l})" "${app}"
  codesign --verify --strict --deep "${app}"
  rm -f "/tmp/${name}.zip"
  ditto -c -k --keepParent "${app}" "/tmp/${name}.zip"
  notarize "/tmp/${name}.zip"
  xcrun stapler staple "${app}"
  spctl -a -vv "${app}" || true

  stage="${dist}/.stage-${name}"
  rm -rf "${stage}"; mkdir -p "${stage}"
  cp -R "${app}" "${stage}/"
  ln -s /Applications "${stage}/Applications"
  cp "${here}/${name:l}/READ ME.txt" "${stage}/Read me.txt" 2>/dev/null || true
  rm -f "${dmg}"
  hdiutil create -volname "${name} 1.0" -srcfolder "${stage}" -ov -format UDZO "${dmg}" >/dev/null
  rm -rf "${stage}"
  notarize "${dmg}"
  xcrun stapler staple "${dmg}"
  spctl -a -t open --context context:primary-signature -v "${dmg}" || true
  echo "   done: ${dmg}"
done
echo "Both apps signed, notarized, stapled. Copy the DMGs to site/downloads/ and deploy the site."
