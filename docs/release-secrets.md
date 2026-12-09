# Apple signing and notarization setup

A public macOS release outside the App Store requires an Apple Developer ID Application signing identity, Hardened Runtime, and notarization.

## 1. Apple Developer membership

Enroll the Apple Account that owns the app in the Apple Developer Program. A free Apple Developer account or an Apple Development certificate is not sufficient for Developer ID distribution.

## 2. Create the Developer ID Application certificate

1. Open Certificates, Identifiers & Profiles in the Apple Developer account.
2. Create a Developer ID Application certificate.
3. Create/download the certificate using a Mac keychain CSR.
4. Export the certificate and private key from Keychain Access as a password-protected .p12 file.
5. Base64-encode the .p12 file for GitHub Actions.

The certificate identity must begin with Developer ID Application:. Do not use Apple Development or Mac App Distribution.

## 3. Create an App Store Connect API key for notarization

Create an App Store Connect API key with the required Developer access. Download its private .p8 file and note the Key ID and Issuer ID. Keep the key private; do not commit it to Git.

## 4. Configure GitHub Actions secrets

In the repository, open Settings → Secrets and variables → Actions and add:

| Secret | Value |
|---|---|
| DEVELOPER_ID_P12_BASE64 | Base64 contents of the exported .p12 file |
| DEVELOPER_ID_P12_PASSWORD | Password used when exporting the .p12 |
| DEVELOPER_ID_APPLICATION | Full identity string, e.g. Developer ID Application: Name (TEAMID) |
| APPLE_API_KEY_P8_BASE64 | Base64 contents of the App Store Connect .p8 private key |
| APPLE_API_KEY_ID | App Store Connect API Key ID |
| APPLE_API_ISSUER_ID | App Store Connect Issuer ID |

Use repository or environment secrets, not workflow source or plaintext variables.

## 5. Local release

After importing the Developer ID certificate into the login keychain and saving the notary credentials in the Keychain profile KRANVAL_NOTARY, run:

    KRANVAL_SIGNING_IDENTITY="Developer ID Application: Name (TEAMID)" Scripts/release.sh

The script checks the Developer ID identity and notary profile, builds the app with Hardened Runtime and a secure timestamp, submits the app and DMG to Apple's notary service, staples both tickets, verifies Gatekeeper acceptance, and writes SHA256SUMS.txt.

## 6. Automated release

The tag-triggered workflow at .github/workflows/release.yml imports the configured certificate into an ephemeral CI keychain, stores the notary API key, runs Scripts/release.sh, and publishes the notarized DMG and checksum file to GitHub Releases.

Never upload a certificate, private key, app-specific password, API key, or keychain export to the source repository.
