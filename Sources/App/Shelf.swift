import Carbon
import Cocoa

class Shelf: NSObject, NSApplicationDelegate {
  let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  let history = History()
  let editor = Editor()
  func edit(_ image: NSImage) {
    // All edits to a single snip share one history entry.
    let id = UUID()
    editor.edit(image) { [weak self] in self?.history.copy(.picture($0), id: id) }
  }
  var capturing = false
  var key: EventHotKeyRef?
  var listKey: EventHotKeyRef?
  var alternate: Bool { UserDefaults.standard.bool(forKey: "alternate") }
  let pop = NSPopover()
  let grid = GridView()
  let scroll = NSScrollView(frame: NSRect(x: 0, y: 8, width: 552, height: 410))
  let heading = NSTextField(labelWithString: "Clipboard")
  var overlays = [NSWindow]()
  func applicationDidFinishLaunching(_ notification: Notification) {
    if CommandLine.arguments.contains("--check-capture") {
      checkCapture()
      return
    }
    status.button?.image = NSImage(
      systemSymbolName: "clipboard", accessibilityDescription: "SnipShelf")
    status.button?.target = self
    status.button?.action = #selector(show)
    registerShortcuts()
    history.onChange = { [weak self] in if self?.pop.isShown == true { self?.refresh() } }
    Timer.scheduledTimer(withTimeInterval: 0.45, repeats: true) { _ in shelf.history.poll() }
  }
  @objc func quit() { NSApp.terminate(nil) }
}
