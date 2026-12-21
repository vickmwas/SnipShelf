import Cocoa

extension Shelf {
  @objc func show() {
    if pop.isShown {
      pop.performClose(nil)
      return
    }
    guard let b = status.button else { return }
    history.poll()
    let vc = panelContent()
    if pop.contentViewController == nil { pop.contentViewController = vc }
    pop.behavior = .transient
    pop.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
  }
  func panelContent() -> NSViewController {
    let vc = pop.contentViewController ?? NSViewController()
    if !vc.isViewLoaded { vc.view = NSView(frame: NSRect(x: 0, y: 0, width: 552, height: 478)) }
    heading.font = .systemFont(ofSize: 19, weight: .bold)
    heading.frame = NSRect(x: 18, y: 434, width: 270, height: 28)
    let snip = NSButton(
      title: "New Snip",
      image: NSImage(systemSymbolName: "scissors", accessibilityDescription: nil)!, target: self,
      action: #selector(capture))
    snip.frame = NSRect(x: 368, y: 430, width: 116, height: 34)
    snip.bezelStyle = .rounded
    snip.toolTip = key == nil ? "Shortcut unavailable" : alternate ? "⇧⌘S" : "⌘S"
    let options = NSButton(
      image: NSImage(systemSymbolName: "ellipsis.circle", accessibilityDescription: "Options")!,
      target: self, action: #selector(settings(_:)))
    options.frame = NSRect(x: 490, y: 430, width: 44, height: 34)
    options.isBordered = false
    scroll.hasVerticalScroller = true
    scroll.drawsBackground = false
    scroll.documentView = grid
    for v in [heading, snip, options, scroll] { vc.view.addSubview(v) }
    refresh()
    scroll.contentView.scroll(to: .zero)
    return vc
  }
  func refresh() {
    heading.stringValue =
      history.paused ? "Clipboard · Paused" : "Clipboard · \(history.entries.count)"
    grid.subviews.forEach { $0.removeFromSuperview() }
    grid.frame = NSRect(
      x: 0, y: 0, width: 530, height: max(410, ((history.entries.count + 1) / 2) * 184))
    if history.entries.isEmpty {
      let empty = NSTextField(
        labelWithString: history.paused
          ? "History is paused" : "Copy text or an image to see it here.")
      empty.alignment = .center
      empty.textColor = .secondaryLabelColor
      empty.frame = NSRect(x: 0, y: 180, width: 530, height: 28)
      grid.addSubview(empty)
    }
    for (n, entry) in history.entries.enumerated() {
      let card = ClipCard(
        frame: NSRect(x: 16 + (n % 2) * 264, y: 4 + (n / 2) * 184, width: 252, height: 172))
      card.identifierKey = entry.0
      card.clip = entry.1
      card.target = self
      card.action = #selector(choose(_:))
      card.title = ""
      switch entry.1 {
      case .text(let s): card.setAccessibilityLabel("Copy " + String(s.prefix(100)))
      case .picture: card.setAccessibilityLabel("Copy image")
      }
      grid.addSubview(card)
    }
  }
  @objc func settings(_ button: NSButton) {
    let menu = NSMenu()
    func item(_ title: String, _ action: Selector) {
      menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
    }
    item(history.paused ? "Resume History" : "Pause History", #selector(toggle))
    item("Clear History", #selector(clear))
    menu.addItem(.separator())
    item(alternate ? "Use ⌘S for Snips" : "Restore Save · Use ⇧⌘S for Snips", #selector(swap))
    item("Quit SnipShelf", #selector(quit))
    menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height), in: button)
  }
  @objc func choose(_ sender: ClipCard) {
    pop.performClose(nil)
    history.choose(sender.identifierKey)
  }
  @objc func clear() {
    history.entries.removeAll()
    refresh()
  }
  @objc func toggle() {
    history.toggle()
    refresh()
  }
}
