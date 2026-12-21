<img src="Assets/AppIcon.png" alt="SnipShelf icon" width="104">

# SnipShelf

A native macOS menu bar utility for capturing, annotating, and reusing screenshots and text. Drag a rectangle, mark it up, and paste directly into another app. Each completed edit replaces the clipboard image.

Built with Swift, AppKit, and ScreenCaptureKit. No third-party dependencies.

## Download

**[Download SnipShelf for macOS (.dmg)](https://github.com/vickmwas/SnipShelf/releases/latest/download/SnipShelf.dmg)** · [Release notes and checksum](https://github.com/vickmwas/SnipShelf/releases/latest)

Requires macOS 15.2 or later on Apple silicon or Intel. No build tools required.

1. Open the DMG and drag **SnipShelf** into **Applications**.
2. Eject the disk image and launch SnipShelf from Applications. Look for the clipboard icon in the menu bar.
3. Choose **New Snip** and grant screen recording access when prompted.

**First launch** — This build uses a local signing certificate and is not notarized by Apple. macOS may block it. Review [Apple’s guidance for opening downloaded apps](https://support.apple.com/en-us/102445) and proceed only if you trust the download.

## SnipShelf in action

### Capture, annotate, and paste

Press **⇧⌘S**, drag to select a region, and draw an arrow. SnipShelf copies each edit automatically. Press **⌘V** in the destination app to paste the annotated image.

![Snipping a chart, marking Saturday’s peak with an arrow, and pasting the annotated chart into Notes](docs/Snipping.gif)

### Browse clipboard history

![Selecting text, copying it with ⌘C, and opening SnipShelf from the menu bar to see the new clipboard card](docs/SnipShelf.gif)

## Everyday use

| Action | Shortcut or control |
| --- | --- |
| Capture a region | ⇧⌘S or **New Snip** |
| Show recent copies | ⇧⌘V or the menu bar clipboard icon |
| Copy a previous item | Click its image or text card |
| Cancel selection | Escape or right-click |
| Undo a mark | ⌘Z in the editor |
| Close the editor | Return or the checkmark |

⌘S stays available for Save. ⇧⌘S can conflict with Save As in some apps. If the shortcut is unavailable, click **New Snip** in the clipboard panel.

Use the pen, arrow, rectangle, highlighter, or text tool. Hover over an icon for its name. Pick a color with the color well. Each screenshot occupies one history entry as you edit it. A selection stays within one display.

## Build from source

Use a recent Swift toolchain and macOS SDK. The build script targets macOS 15.2 and produces a universal binary for Apple silicon and Intel. Development builds have been compiled on Apple silicon with macOS 27.2 and Swift 6.4.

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

Keep using the same certificate and bundle identifier across updates. Quit SnipShelf before rebuilding. The build verifies the signature and pins the designated requirement to the signing certificate. A local signature is suitable for development on your Mac. For a Gatekeeper-verified release, use Developer ID signing and Apple notarization. Run `bash package.sh` after building to create the DMG and SHA-256 checksum.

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

## Roadmap

These priorities may change as we gather feedback.

### High priority

- [ ] Search clipboard history.
- [ ] Pin favorite clipboard items for quick access.
- [ ] Blur or pixelate selected areas of a screenshot.
- [ ] Extract text from screenshots using optical character recognition (OCR).
- [ ] Customize keyboard shortcuts for snipping and clipboard history.

### Medium priority

- [ ] Offer an option to keep clipboard history between sessions.
- [ ] Add numbered markers to screenshots for step-by-step instructions.
- [ ] Capture scrolling content beyond the visible screen.
- [ ] Paste clipboard text without formatting.
- [ ] Automatically detect and redact sensitive information in screenshots.

## Development

| Directory | Responsibility |
| --- | --- |
| [App](Sources/App) | Startup, global shortcuts, and coordination between features |
| [Clipboard](Sources/Clipboard) | Pasteboard polling, history limits, and card previews |
| [Capture](Sources/Capture) | Region selection, ScreenCaptureKit, and permission diagnostics |
| [Annotation](Sources/Annotation) | Editor toolbar, drawing canvas, and mark rendering |

`build.sh` builds and signs the app bundle. Keep changes in focused commits. Before submitting capture changes, verify selection in both drag directions, cancellation, consecutive captures, and clipboard updates after undo. Keep signing keys, app bundles, and personal screenshots out of Git.
