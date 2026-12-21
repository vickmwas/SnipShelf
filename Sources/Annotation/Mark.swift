import Cocoa

struct Mark {
  var tool: Int
  var color: NSColor
  var points: [CGPoint]
  var label = ""
  func paint() {
    let a = points.first!
    let b = points.last!
    let path = NSBezierPath()
    path.lineWidth = 4
    path.lineCapStyle = .round
    path.lineJoinStyle = .round
    color.set()
    switch tool {
    case 0:
      path.move(to: a)
      for p in points { path.line(to: p) }
    case 1:
      path.move(to: a)
      path.line(to: b)
      let angle = atan2(b.y - a.y, b.x - a.x)
      for d in [angle - 0.48, angle + 0.48] {
        path.move(to: b)
        path.line(to: CGPoint(x: b.x - 18 * cos(d), y: b.y - 18 * sin(d)))
      }
    case 2:
      path.appendRect(
        CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y)))
    case 3:
      path.lineWidth = 22
      color.withAlphaComponent(0.35).set()
      path.move(to: a)
      path.line(to: b)
    default:
      (label as NSString).draw(
        at: a, withAttributes: [.font: NSFont.boldSystemFont(ofSize: 22), .foregroundColor: color])
    }
    path.stroke()
  }
}
