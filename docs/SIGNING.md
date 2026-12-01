# Signing the desktop installers (issue #38)

The installers built by `.github/workflows/installers.yml` are unsigned today. The pipeline is ready to sign them:
every signing step is skipped until its secrets exist, so nothing changes until the King buys a certificate and adds
the secrets (Settings > Secrets and variables > Actions). Prices are indicative (late 2026); check them before buying.

## What players see today

| platform | unsigned (today)                                                                                                                                                                                                                    | signed                                                                                                                                                                  |
| -------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Windows  | SmartScreen: "Windows protected your PC", unknown publisher; the player clicks "More info" > "Run anyway". Some antivirus tools flag unsigned Electron apps.                                                                        | Publisher "Naranxia ..." shown in the UAC/SmartScreen dialogs. The SmartScreen warning fades once the certificate has earned reputation (downloads over days or weeks). |
| macOS    | Gatekeeper refuses to open the app ("cannot be opened" or "damaged"). Since macOS 15 the right-click > Open bypass is gone: System Settings > Privacy & Security > "Open Anyway", or `xattr -dr com.apple.quarantine Naranxia.app`. | Signed with Developer ID and notarized: the app opens after one "downloaded from the Internet" confirmation.                                                            |
| Linux    | nothing (no signing culture for tarballs)                                                                                                                                                                                           | optional: publish a SHA-256 sum next to the tarball                                                                                                                     |

Game updates are not affected: the launcher downloads only `naranxia.html` from the release (over HTTPS) and never
replaces its own executable, so signing helps new installs only. Already installed launchers keep working unsigned.

## Windows options

Since June 2023 a CA may no longer hand out a code-signing key as a `.pfx` file: the key must live in a hardware token or
a cloud HSM. That rules out the old "PFX in a secret" setup; the realistic choices for CI are cloud signing services.
Since March 2024 an EV certificate no longer removes the SmartScreen warning instantly: OV and EV both build reputation.
So EV is not worth its price for this game.

| option                                                                                                  | cost (approx.)                                             | who can buy                                                                    | CI on Linux                                                                                       | verdict                                                                                                                                      |
| ------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------- | ------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| Azure Artifact Signing (ex "Trusted Signing")                                                           | Basic tier about 10 USD / month (5000 signatures)          | organisations in the US, Canada, EU, UK; individuals only in the US and Canada | yes (jsign, store type `TRUSTEDSIGNING`)                                                          | cheapest and simplest **if** the King has a registered business (French SIREN, as an organisation). Not open to a French private individual. |
| Certum "Open Source Code Signing" (cloud SimplySign)                                                    | about 50 to 90 EUR / year                                  | individuals, for an open-source project                                        | possible (jsign has a `CERTUM` store type, but SimplySign needs a time-based code, awkward in CI) | only if the repository becomes open source (today `license: UNLICENSED`)                                                                     |
| OV certificate from a CA with a cloud HSM (SSL.com eSigner, DigiCert KeyLocker, Sectigo via a reseller) | 200 to 400 EUR / year, plus per-signature fees at some CAs | individuals (identity check) and companies                                     | yes (jsign `ESIGNER`, `DIGICERTONE`)                                                              | the fallback for a French individual                                                                                                         |
| EV certificate                                                                                          | 300 to 600 EUR / year                                      | registered companies only                                                      | as above                                                                                          | no benefit over OV for SmartScreen since 2024                                                                                                |

Recommendation: no business -> stay unsigned (and explain "More info > Run anyway" on the download page), or an OV cloud
certificate if the warnings cost players. With a business -> Azure Artifact Signing.

## macOS

Apple Developer Program: 99 USD / year (individual membership is fine, the name shown is the King's legal name).
It gives a "Developer ID Application" certificate (export it from Keychain as `.p12`) and an App Store Connect API key
for notarization. The workflow signs with the hardened runtime and the Electron entitlements in
`apps/desktop/entitlements.mac.plist`, notarizes, staples, then zips. It uses `rcodesign` so it stays on the Linux runner.
Without the membership the Mac builds remain usable only through "Open Anyway".

## Secrets the King adds later

Windows (all through `tools/sign_win.sh`, jsign):

| secret                                                      | value                                                                                           |
| ----------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| `WIN_SIGN_STORETYPE`                                        | `TRUSTEDSIGNING`, `ESIGNER`, `DIGICERTONE`, `PKCS12`, ... (its presence switches signing on)    |
| `WIN_SIGN_KEYSTORE`                                         | Azure: endpoint, e.g. `weu.codesigning.azure.net`; other services: see the jsign docs           |
| `WIN_SIGN_ALIAS`                                            | Azure: `<account>/<certificate profile>`; others: key alias                                     |
| `WIN_SIGN_STOREPASS`                                        | password or API credentials of the service (not used for Azure)                                 |
| `WIN_SIGN_CERT_B64`                                         | only for `PKCS12` (a self-made test certificate or a legacy file): the file in base64           |
| `AZURE_TENANT_ID`, `AZURE_CLIENT_ID`, `AZURE_CLIENT_SECRET` | only for Azure: an app registration with the role "Artifact Signing Certificate Profile Signer" |

macOS (through `tools/sign_mac.sh`, rcodesign):

| secret                                                            | value                                                                                                                |
| ----------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------- |
| `MAC_CERT_P12_B64`                                                | the Developer ID Application `.p12` in base64 (its presence switches signing on)                                     |
| `MAC_CERT_PASSWORD`                                               | the `.p12` password                                                                                                  |
| `MAC_NOTARY_ISSUER`, `MAC_NOTARY_KEY_ID`, `MAC_NOTARY_KEY_P8_B64` | App Store Connect API key (issuer id, key id, the `.p8` in base64); without them the app is signed but not notarized |

What gets signed: `Naranxia.exe`, then `Naranxia-Setup-Windows.exe` (the NSIS uninstaller stays unsigned; it is run
from Windows settings and does not trigger SmartScreen), and both `Naranxia.app` bundles.

## First signed run (to do once, when a secret is added)

1. Run "Build installers" by hand (Actions tab) and read the "Sign" steps.
2. Windows: right-click the setup > Properties > Digital Signatures shows the publisher and a timestamp.
3. macOS: `spctl -a -vv Naranxia.app` says "source=Notarized Developer ID". The rcodesign entitlement scoping for the
   Electron helper apps is the part most likely to need a fix on that first run.
4. The tool versions are pinned in the scripts (`JSIGN_VER`, `RCODESIGN_VER`); bump them deliberately.
