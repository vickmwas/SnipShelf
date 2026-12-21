import Cocoa

final class GridView: NSView { override var isFlipped: Bool { true } }
final class ClipCard: NSButton {
  var identifierKey = UUID()
  var clip: Clip = .text("")
  var hover = false
  override var isFlipped: Bool { true }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    trackingAreas.forEach(removeTrackingArea)
    addTrackingArea(
      NSTrackingArea(
        rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited], owner: self))
  }
  override func mouseEntered(with event: NSEvent) {
    hover = true
    needsDisplay = true
  }
  override func mouseExited(with event: NSEvent) {
    hover = false
    needsDisplay = true
  }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
  override func draw(_ dirtyRect: NSRect) {
    let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 13, yRadius: 13)
    NSColor.controlBackgroundColor.setFill()
    path.fill()
    (hover ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
    path.lineWidth = hover ? 2 : 1
    path.stroke()
    let box = NSRect(x: 14, y: 40, width: bounds.width - 28, height: bounds.height - 54)
    let label: String
    switch clip {
    case .text(let s):
      label = "Text"
      let style = NSMutableParagraphStyle()
      style.lineBreakMode = .byWordWrapping
      style.lineSpacing = 3
      (String(s.prefix(600)) as NSString).draw(
        with: box, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
        attributes: [
          .font: NSFont.systemFont(ofSize: 14), .foregroundColor: NSColor.labelColor,
          .paragraphStyle: style,
        ])
    case .picture(let image):
      let size = image.size
      guard size.width > 0, size.height > 0 else { return }
      let scale = min(box.width / size.width, box.height / size.height)
      let w = size.width * scale
      let h = size.height * scale
      image.draw(
        in: NSRect(x: box.midX - w / 2, y: box.midY - h / 2, width: w, height: h), from: .zero,
        operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
      label = "Image"
    }
    (label as NSString).draw(
      at: NSPoint(x: 14, y: 12),
      withAttributes: [
        .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
        .foregroundColor: NSColor.secondaryLabelColor,
      ])
    if hover {
      ("Copy" as NSString).draw(
        at: NSPoint(x: bounds.width - 48, y: 12),
        withAttributes: [
          .font: NSFont.boldSystemFont(ofSize: 12), .foregroundColor: NSColor.controlAccentColor,
        ])
    }
  }
}
