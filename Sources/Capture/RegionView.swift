import Cocoa

final class SelectorWindow: NSWindow {
  override var canBecomeKey: Bool { true }
}
final class RegionView: NSView {
  var start = CGPoint.zero
  var area = CGRect.zero
  var finish: ((CGRect?) -> Void)?
  override var acceptsFirstResponder: Bool { true }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.black.withAlphaComponent(0.28).setFill()
    bounds.fill(using: .copy)
    NSColor.black.withAlphaComponent(0.001).setFill()
    area.fill(using: .copy)
    NSColor.white.setStroke()
    NSBezierPath(rect: area).stroke()
  }
  override func mouseDown(with e: NSEvent) { start = e.locationInWindow }
  override func mouseDragged(with e: NSEvent) {
    let end = e.locationInWindow
    area = CGRect(x: start.x, y: start.y, width: end.x - start.x, height: end.y - start.y)
      .standardized.intersection(bounds)
    needsDisplay = true
  }
  override func mouseUp(with e: NSEvent) {
    mouseDragged(with: e)
    finish?(area.width >= 2 && area.height >= 2 ? window?.convertToScreen(area.integral) : nil)
  }
  override func cancelOperation(_ sender: Any?) { finish?(nil) }
  override func rightMouseDown(with e: NSEvent) { finish?(nil) }
}
