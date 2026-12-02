# GitHub releases

The release workflow builds and tests the tagged commit, ad hoc signs both macOS
apps, and creates a **draft** GitHub release with four downloads and
`SHA256SUMS.txt`. Publish the draft after downloading and checking the apps.
No Apple Developer membership, certificate, notarization credentials, or GitHub
signing secrets are needed. No release is created unless all builds, tests and
signature checks succeed.

| Download | Requirements | Signing |
| --- | --- | --- |
| `darwin-arm64.zip` | Apple Silicon, macOS 15+ | Ad hoc signed; not notarized |
| `darwin-amd64.zip` | Intel, macOS 15+ | Ad hoc signed; not notarized |
| `windows-amd64.zip` | Windows x64, Microsoft Edge WebView2 Runtime | Unsigned |
| `linux-amd64.tar.gz` | Ubuntu 24.04+ or compatible, GTK4 and WebKitGTK 6 | Unsigned |

The macOS baseline is conservative: the CI runner's macOS version. Older macOS
versions need native compatibility testing before lowering the deployment target.
Linux binaries are dynamically linked; they are not portable to every distribution.
On Ubuntu, install runtime libraries with
`sudo apt install libgtk-4-1 libwebkitgtk-6.0-4`. Windows downloads may trigger
SmartScreen until Windows signing is added. These are archives, not installers.

## macOS signing and first launch

Ad hoc signing (`codesign --sign -`) seals the app's contents without a certificate.
It does not establish a trusted publisher identity or satisfy Gatekeeper's
Developer ID and notarization checks. A valid signature is useful for execution
and integrity checks, but is not a guarantee that a downloaded app opens without
an additional user approval. Internal distribution and providing software without
guarantees do not change Gatekeeper's behavior.

For a downloaded app that you trust:

1. Extract the ZIP and move **PDF Slide Viewer.app** to Applications.
2. Try to open the app through Finder.
3. If macOS blocks it as an unidentified developer or unnotarized app, open
   **System Settings → Privacy & Security**, scroll to Security and choose
   **Open Anyway**, then confirm the prompt.

Apple documents this per-app override in
[Safely open apps on your Mac](https://support.apple.com/en-us/102445).
Company-managed Macs may prohibit overrides; ask company IT to approve or deploy
the app in that case. Do not disable Gatekeeper globally. A failed signature check
or an explicit malware warning needs investigation rather than these instructions.

Developer ID signing and notarization can be added later if a trusted publisher
identity and smoother first launch become necessary. That route requires Apple
Developer Program membership and credentials; ad hoc signatures cannot be notarized.
See [Apple's notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

## Cut a release

Merge the workflows and code to `main`, and wait for CI to pass. Choose a numeric
version; the tag supplies the macOS bundle version and archive names. The
frontend package version is not used as the release version.

```sh
git tag v0.1.0
git push origin v0.1.0
```

The tag must match `vMAJOR.MINOR.PATCH`; prerelease suffixes are not supported yet.
The workflow uses GitHub's built-in token; no personal access token is required.
Only the final release job receives `contents: write`.
When the workflow completes:

1. Open the draft in GitHub Releases and review the generated notes, including
   the macOS first-launch instructions.
2. Download the archive for your Mac, extract it, and open the app through Finder
   following the instructions above. Check opening a PDF and presenting on a second
   display. Arrange the equivalent smoke check on Intel Mac, Windows and Linux
   before claiming support there.
3. Verify the archive checksums (`shasum -a 256 -c SHA256SUMS.txt` if all archives
   are downloaded) and publish the draft when ready.

To retry, rerun the failed jobs. To rebuild everything, rerun all jobs or manually
dispatch **Release** selecting the existing tag. Reruns may replace assets on an
existing draft, but refuse to change a published release. Fix code under a new
version tag rather than moving a released tag.

Regular CI also uploads test archives with version `0.0.0` (retained for 14 days).
Those macOS bundles have not gone through the release signing step. Distribute
the ad hoc signed release assets to Mac users.

## Local packaging and verification

```sh
VERSION=0.1.0 ./scripts/package-macos.sh
./scripts/sign-macos.sh build/bin/pdf-slide-viewer-0.1.0-darwin-arm64.zip
codesign --verify --deep --strict --verbose=2 'build/bin/PDF Slide Viewer.app'
codesign --display --verbose=2 'build/bin/PDF Slide Viewer.app'
```

The display output should include `Signature=adhoc`. `spctl --assess` can reject
this app because it is not notarized or signed by a recognized developer; it is
not used as a success criterion for ad hoc releases. Notarization and stapling
are not part of this pipeline.

`BUILD_FRONTEND=0` skips npm installation/build when assets have already been
built. Production binaries use Wails' `production` build tag and stripped symbols;
Windows uses the GUI subsystem. The bundle identifier is
`io.github.mtaschenberger.pdf-slide-viewer`; keep it stable across releases.
The app currently contains one executable and no nested frameworks/helpers. If
that changes, sign nested code individually before signing the enclosing bundle.
No extra entitlements or hardened-runtime exceptions are granted.

Runner reference: [GitHub runner images](https://github.com/actions/runner-images).
