import Cocoa

enum Clip {
  case text(String)
  case picture(NSImage)
  func write(to board: NSPasteboard) {
    board.clearContents()
    switch self {
    case .text(let s): board.setString(s, forType: .string)
    case .picture(let i): board.writeObjects([i])
    }
  }
  var cost: Int {
    switch self {
    case .text(let s): return s.utf8.count
    case .picture(let i):
      return i.representations.map { $0.pixelsWide * $0.pixelsHigh * 4 }.max() ?? 0
    }
  }
}
