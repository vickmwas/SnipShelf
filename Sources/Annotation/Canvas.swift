import Cocoa

class Canvas: NSView {
  var base = NSImage()
  var marks = [Mark]()
  var draft: Mark?
  var tool = 0
  var ink: NSColor = .systemRed
  var changed: ((NSImage) -> Void)?
  var fit: CGRect { aspectFit(base.size, bounds) }
  func aspectFit(_ s: CGSize, _ box: CGRect) -> CGRect {
    let k = min(box.width / s.width, box.height / s.height)
    return CGRect(
      x: box.midX - s.width * k / 2, y: box.midY - s.height * k / 2, width: s.width * k,
      height: s.height * k)
  }
  func paint() {
    base.draw(in: CGRect(origin: .zero, size: base.size))
    marks.forEach { $0.paint() }
    draft?.paint()
  }
  override func draw(_ dirtyRect: NSRect) {
    let f = fit
    NSGraphicsContext.saveGraphicsState()
    f.clip()
    let t = NSAffineTransform()
    t.translateX(by: f.minX, yBy: f.minY)
    t.scale(by: f.width / base.size.width)
    t.concat()
    paint()
    NSGraphicsContext.restoreGraphicsState()
  }
  // Render at the original pixel dimensions even when the preview is scaled.
  func publish() {
    needsDisplay = true
    guard !marks.isEmpty else {
      changed?(base)
      return
    }
    let r = base.representations[0]
    guard
      let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: r.pixelsWide, pixelsHigh: r.pixelsHigh, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0),
      let ctx = NSGraphicsContext(bitmapImageRep: bitmap)
    else { return }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx
    ctx.cgContext.scaleBy(
      x: CGFloat(r.pixelsWide) / base.size.width, y: CGFloat(r.pixelsHigh) / base.size.height)
    paint()
    NSGraphicsContext.restoreGraphicsState()
    bitmap.size = base.size
    let image = NSImage(size: base.size)
    image.addRepresentation(bitmap)
    changed?(image)
  }
  func point(_ e: NSEvent) -> CGPoint {
    let p = convert(e.locationInWindow, from: nil)
    let k = base.size.width / fit.width
    return CGPoint(x: (p.x - fit.minX) * k, y: (p.y - fit.minY) * k)
  }
  override func mouseDown(with e: NSEvent) {
    let p = point(e)
    guard CGRect(origin: .zero, size: base.size).contains(p) else { return }
    var m = Mark(tool: tool, color: ink, points: [p])
    if tool == 4 {
      let alert = NSAlert()
      alert.messageText = "Add text"
      let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 26))
      alert.accessoryView = field
      alert.addButton(withTitle: "Add")
      alert.addButton(withTitle: "Cancel")
      alert.window.initialFirstResponder = field
      guard alert.runModal() == .alertFirstButtonReturn, !field.stringValue.isEmpty else { return }
      m.label = field.stringValue
      marks.append(m)
      publish()
    } else {
      draft = m
    }
  }
  override func mouseDragged(with e: NSEvent) {
    draft?.points.append(point(e))
    needsDisplay = true
  }
  override func mouseUp(with e: NSEvent) {
    guard var m = draft else { return }
    m.points.append(point(e))
    marks.append(m)
    draft = nil
    publish()
  }
}
