import Cocoa

final class Editor: NSObject {
  var window: NSWindow?
  func edit(_ image: NSImage, onChange: @escaping (NSImage) -> Void) {
    let w = makeWindow(image, onChange: onChange)
    window = w
    w.center()
    NSApp.activate(ignoringOtherApps: true)
    w.makeKeyAndOrderFront(nil)
  }
  func makeWindow(_ image: NSImage, onChange: @escaping (NSImage) -> Void) -> NSWindow {
    let canvas = Canvas()
    canvas.base = image
    canvas.changed = onChange
    canvas.publish()
    let w = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 860, height: 560),
      styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false
    )
    w.isReleasedWhenClosed = false
    w.title = "SnipShelf   ·   Edits copy automatically"
    w.contentMinSize = NSSize(width: 600, height: 240)
    let labels = ["Pen", "Arrow", "Box", "Highlight", "Text"]
    let icons = zip(["pencil", "arrow.up.right", "rectangle", "highlighter", "textformat"], labels)
      .map { NSImage(systemSymbolName: $0.0, accessibilityDescription: $0.1)! }
    let tools = NSSegmentedControl(
      images: icons, trackingMode: .selectOne, target: self, action: #selector(selectTool(_:)))
    for i in labels.indices {
      tools.setToolTip(labels[i], forSegment: i)
      tools.setWidth(44, forSegment: i)
    }
    tools.controlSize = .large
    tools.selectedSegment = 0
    let color = NSColorWell()
    color.color = canvas.ink
    color.target = self
    color.action = #selector(tint(_:))
    color.widthAnchor.constraint(equalToConstant: 48).isActive = true
    let undo = NSButton(
      image: NSImage(systemSymbolName: "arrow.uturn.backward", accessibilityDescription: "Undo")!,
      target: self, action: #selector(back))
    undo.toolTip = "Undo"
    undo.controlSize = .large
    undo.keyEquivalent = "z"
    undo.keyEquivalentModifierMask = .command
    let done = NSButton(
      image: NSImage(systemSymbolName: "checkmark.circle.fill", accessibilityDescription: "Done")!,
      target: self, action: #selector(close))
    done.toolTip = "Done"
    done.controlSize = .large
    done.keyEquivalent = "\r"
    let bar = NSStackView(views: [tools, color, undo, done])
    let root = w.contentView!
    for v in [canvas, bar] {
      v.translatesAutoresizingMaskIntoConstraints = false
      root.addSubview(v)
    }
    NSLayoutConstraint.activate([
      bar.centerXAnchor.constraint(equalTo: root.centerXAnchor),
      bar.topAnchor.constraint(equalTo: root.topAnchor, constant: 12),
      canvas.topAnchor.constraint(equalTo: bar.bottomAnchor, constant: 12),
      canvas.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 12),
      canvas.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -12),
      canvas.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -12),
    ])
    return w
  }
  var canvas: Canvas? { window?.contentView?.subviews.first as? Canvas }
  @objc func selectTool(_ s: NSSegmentedControl) { canvas?.tool = s.selectedSegment }
  @objc func tint(_ s: NSColorWell) { canvas?.ink = s.color }
  @objc func back() {
    if let c = canvas, !c.marks.isEmpty {
      c.marks.removeLast()
      c.publish()
    }
  }
  @objc func close() {
    window?.close()
    window = nil
  }
}
