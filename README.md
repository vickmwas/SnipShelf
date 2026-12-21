<img src="Assets/AppIcon.png" alt="SnipShelf icon" width="104">

# SnipShelf

A native macOS menu bar utility for capturing, annotating, and reusing screenshots and text. Drag a rectangle, mark it up, and paste directly into another app. Each completed edit replaces the clipboard image.

Built with Swift, AppKit, and ScreenCaptureKit. No third-party dependencies.

## Screenshots

These views use sample clipboard entries and a fictional download chart.

### Annotate a snip

Draw an arrow, add a label, then paste the result directly into a message.

<img src="docs/annotation.png" alt="Annotation toolbar and a red arrow pointing to Saturday’s peak on a bar chart" width="740">

### Browse recent copies

Click a card to put its text or full image back on the clipboard.

<img src="docs/clipboard.png" alt="Clipboard panel showing an annotated chart, two text cards and the SnipShelf icon" width="552">

## Everyday use

| Action | Shortcut or control |
| --- | --- |
| Capture a region | ⌘S or **New Snip** |
| Show recent copies | ⇧⌘V or the menu bar clipboard icon |
| Copy a previous item | Click its image or text card |
| Cancel selection | Escape or right-click |
| Undo a mark | ⌘Z in the editor |
| Close the editor | Return or the checkmark |

**⌘S overrides Save in other apps while SnipShelf runs.** Open the clipboard panel, click the ellipsis, and choose **Restore Save** to switch capture to ⇧⌘S. That combination can conflict with Save As.

Use the pen, arrow, rectangle, highlighter, or text tool. Hover over an icon for its name. Pick a color with the color well. Each screenshot occupies one history entry as you edit it. A selection stays within one display.

## Build from source

This repository ships source only. Use a Mac with a recent Swift toolchain and macOS SDK. ScreenCaptureKit region capture requires macOS 15.2 or newer. The build script targets the host toolchain's default OS and architecture. Development builds have been compiled on Apple silicon with macOS 27.2 and Swift 6.4.

1. Install Xcode Command Line Tools with `xcode-select --install` if needed.
2. In Keychain Access, use **Certificate Assistant → Create a Certificate**. Name it **SnipShelf Local Development**, select **Self Signed Root** and **Code Signing**, and keep the private key in your login keychain. Alternatively, use an existing Apple Development signing identity.
3. Build and launch from the repository root.

```sh
git clone https://github.com/vickmwas/SnipShelf.git
cd SnipShelf
bash build.sh
open SnipShelf.app
```

For a different signing identity, use its exact Keychain name.

```sh
security find-identity -p codesigning
SIGN_IDENTITY="Your certificate name" bash build.sh
```

Keep using the same certificate and bundle identifier across updates. Quit SnipShelf before rebuilding. The build verifies the signature and pins the designated requirement to the signing certificate. A local signature is suitable for development on your Mac. Public binary distribution requires separate signing and notarization.

## Screen recording access

Choose **New Snip** to request access. In **System Settings → Privacy & Security → Screen & System Audio Recording**, enable SnipShelf, then quit and reopen it. The app captures a still image without recording audio.

If you switched from an ad hoc build or changed certificates, remove the old SnipShelf entry and use **+** to add the exact app you built. Running multiple copies can cause shortcut conflicts.

### Check the installed build

Run these commands from the directory containing the app.

```sh
codesign --verify --strict SnipShelf.app
codesign -d -r- SnipShelf.app
result=$(mktemp)
open -n -W --stdout "$result" SnipShelf.app --args --check-capture
cat "$result"
```

The diagnostic checks existing access without requesting permission. With access enabled, it attempts two consecutive 2 × 2 pixel captures at the display origin and discards both. Expect `Two captures succeeded`. If it reports `Access not granted`, check the permission entry and restart the app. For an interactive check, take two snips, annotate each, and paste each into a document.

## Clipboard privacy

- History lives in memory and clears on quit. It holds up to 30 entries with an estimated 160 MB limit.
- The app polls the system clipboard for text and images. It skips file URLs and several common concealed, transient, and password-manager markers. Apps can copy secrets without marking them. Use **Pause History** before copying sensitive content.
- **Clear History** removes the cards. The current system clipboard remains available to other apps.
- SnipShelf does not upload clipboard contents or save screenshots to a temporary file. macOS clipboard features and other clipboard managers can still access copied data.

## Development

| Directory | Responsibility |
| --- | --- |
| [App](Sources/App) | Startup, global shortcuts, and coordination between features |
| [Clipboard](Sources/Clipboard) | Pasteboard polling, history limits, and card previews |
| [Capture](Sources/Capture) | Region selection, ScreenCaptureKit, and permission diagnostics |
| [Annotation](Sources/Annotation) | Editor toolbar, drawing canvas, and mark rendering |

`build.sh` builds and signs the app bundle. Keep changes in focused commits. Before submitting capture changes, verify selection in both drag directions, cancellation, consecutive captures, and clipboard updates after undo. Keep signing keys, app bundles, and personal screenshots out of Git.
