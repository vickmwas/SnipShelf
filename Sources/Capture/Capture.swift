import Cocoa
import ScreenCaptureKit

extension Shelf {
  func permissionHelp() {
    let alert = NSAlert()
    alert.messageText = "SnipShelf needs screen recording access"
    alert.informativeText =
      "Enable this copy of SnipShelf in Screen & System Audio Recording, then quit and reopen it. If an older copy is listed, remove that entry first."
    alert.addButton(withTitle: "Open Settings")
    alert.addButton(withTitle: "Cancel")
    NSApp.activate(ignoringOtherApps: true)
    if alert.runModal() == .alertFirstButtonReturn {
      NSWorkspace.shared.open(
        URL(
          string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
    }
  }
  @objc func capture() {
    guard !capturing else { return }
    capturing = true
    pop.performClose(nil)
    if !CGPreflightScreenCaptureAccess() {
      defer { capturing = false }
      if !UserDefaults.standard.bool(forKey: "requestedScreenKit") {
        UserDefaults.standard.set(true, forKey: "requestedScreenKit")
        _ = CGRequestScreenCaptureAccess()
      } else {
        permissionHelp()
      }
      return
    }
    editor.window?.orderOut(nil)
    NSApp.activate(ignoringOtherApps: true)
    for screen in NSScreen.screens {
      let w = SelectorWindow(
        contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
      w.level = .screenSaver
      w.isOpaque = false
      w.backgroundColor = .clear
      w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
      let view = RegionView(frame: CGRect(origin: .zero, size: screen.frame.size))
      view.finish = { [weak self] rect in self?.selected(rect) }
      w.contentView = view
      overlays.append(w)
      w.makeKeyAndOrderFront(nil)
      w.makeFirstResponder(view)
    }
  }
  func selected(_ rect: CGRect?) {
    guard !overlays.isEmpty else { return }
    overlays.forEach { $0.orderOut(nil) }
    overlays.removeAll()
    guard let rect, let top = NSScreen.screens.first?.frame.maxY else {
      capturing = false
      return
    }
    // AppKit measures from the bottom. ScreenCaptureKit uses the top of the primary display.
    let region = CGRect(x: rect.minX, y: top - rect.maxY, width: rect.width, height: rect.height)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
      SCScreenshotManager.captureImage(in: region) { image, error in
        DispatchQueue.main.async {
          self.capturing = false
          if let image {
            self.edit(NSImage(cgImage: image, size: rect.size))
          } else if let error {
            NSApp.presentError(error)
          }
        }
      }
    }
  }
}
