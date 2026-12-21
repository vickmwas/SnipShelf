import Cocoa
import ScreenCaptureKit
import Carbon

let board = NSPasteboard.general
enum Clip {
    case text(String), picture(NSImage)
    func write() {
        board.clearContents()
        switch self {
        case .text(let s): board.setString(s, forType:.string)
        case .picture(let i): board.writeObjects([i])
        }
    }
    var cost:Int {
        switch self {
        case .text(let s): return s.utf8.count
        case .picture(let i): return i.representations.map{$0.pixelsWide * $0.pixelsHigh * 4}.max() ?? 0
        }
    }
}
struct Mark {
    var tool:Int
    var color:NSColor
    var points:[CGPoint]
    var label = ""
    func paint() {
        let a = points.first!, b = points.last!
        let path = NSBezierPath()
        path.lineWidth = 4
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        color.set()
        switch tool {
        case 0:
            path.move(to:a)
            for p in points { path.line(to:p) }
        case 1:
            path.move(to:a)
            path.line(to:b)
            let angle = atan2(b.y-a.y,b.x-a.x)
            for d in [angle-0.48,angle+0.48] {
                path.move(to:b)
                path.line(to:CGPoint(x:b.x-18*cos(d),y:b.y-18*sin(d)))
            }
        case 2:
            path.appendRect(CGRect(x:min(a.x,b.x),y:min(a.y,b.y),width:abs(b.x-a.x),height:abs(b.y-a.y)))
        case 3:
            path.lineWidth = 22
            color.withAlphaComponent(0.35).set()
            path.move(to:a)
            path.line(to:b)
        default:
            (label as NSString).draw(at:a,withAttributes:[.font:NSFont.boldSystemFont(ofSize:22),.foregroundColor:color])
        }
        path.stroke()
    }
}
class Canvas:NSView {
    var base = NSImage()
    var marks = [Mark]()
    var draft:Mark?
    var tool = 0
    var ink:NSColor = .systemRed
    var changed:((NSImage)->Void)?
    var fit:CGRect { AVFit(base.size,bounds) }
    func AVFit(_ s:CGSize,_ box:CGRect)->CGRect {
        let k = min(box.width/s.width,box.height/s.height)
        return CGRect(x:box.midX-s.width*k/2,y:box.midY-s.height*k/2,width:s.width*k,height:s.height*k)
    }
    func paint() {
        base.draw(in:CGRect(origin:.zero,size:base.size))
        marks.forEach{$0.paint()}
        draft?.paint()
    }
    override func draw(_ dirtyRect:NSRect) {
        let f = fit
        NSGraphicsContext.saveGraphicsState()
        f.clip()
        let t = NSAffineTransform()
        t.translateX(by:f.minX,yBy:f.minY)
        t.scale(by:f.width/base.size.width)
        t.concat()
        paint()
        NSGraphicsContext.restoreGraphicsState()
    }
    func publish() {
        needsDisplay = true
        guard !marks.isEmpty else { changed?(base); return }
        let r = base.representations[0]
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:r.pixelsWide,pixelsHigh:r.pixelsHigh,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0),
              let ctx = NSGraphicsContext(bitmapImageRep:bitmap) else {return}
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = ctx
        ctx.cgContext.scaleBy(x:CGFloat(r.pixelsWide)/base.size.width,y:CGFloat(r.pixelsHigh)/base.size.height)
        paint()
        NSGraphicsContext.restoreGraphicsState()
        bitmap.size = base.size
        let image = NSImage(size:base.size)
        image.addRepresentation(bitmap)
        changed?(image)
    }
    func point(_ e:NSEvent)->CGPoint {
        let p = convert(e.locationInWindow,from:nil)
        let k = base.size.width/fit.width
        return CGPoint(x:(p.x-fit.minX)*k,y:(p.y-fit.minY)*k)
    }
    override func mouseDown(with e:NSEvent) {
        let p = point(e)
        guard CGRect(origin:.zero,size:base.size).contains(p) else{return}
        var m = Mark(tool:tool,color:ink,points:[p])
        if tool == 4 {
            let alert = NSAlert()
            alert.messageText = "Add text"
            let field = NSTextField(frame:NSRect(x:0,y:0,width:300,height:26))
            alert.accessoryView = field
            alert.addButton(withTitle:"Add")
            alert.addButton(withTitle:"Cancel")
            alert.window.initialFirstResponder = field
            guard alert.runModal() == .alertFirstButtonReturn,!field.stringValue.isEmpty else{return}
            m.label = field.stringValue
            marks.append(m)
            publish()
        } else { draft = m }
    }
    override func mouseDragged(with e:NSEvent) {
        draft?.points.append(point(e))
        needsDisplay = true
    }
    override func mouseUp(with e:NSEvent) {
        guard var m = draft else{return}
        m.points.append(point(e))
        marks.append(m)
        draft = nil
        publish()
    }
}
final class GridView:NSView { override var isFlipped:Bool { true } }
final class ClipCard:NSButton {
    var identifierKey = UUID()
    var clip:Clip = .text("")
    var hover = false
    override var isFlipped:Bool { true }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect:.zero,options:[.activeAlways,.inVisibleRect,.mouseEnteredAndExited],owner:self))
    }
    override func mouseEntered(with event:NSEvent){ hover = true; needsDisplay = true }
    override func mouseExited(with event:NSEvent){ hover = false; needsDisplay = true }
    override func resetCursorRects(){addCursorRect(bounds,cursor:.pointingHand)}
    override func draw(_ dirtyRect:NSRect) {
        let path = NSBezierPath(roundedRect:bounds.insetBy(dx:1,dy:1),xRadius:13,yRadius:13)
        NSColor.controlBackgroundColor.setFill()
        path.fill()
        (hover ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
        path.lineWidth = hover ? 2 : 1
        path.stroke()
        let box = NSRect(x:14,y:40,width:bounds.width-28,height:bounds.height-54)
        let label:String
        switch clip {
        case .text(let s):
            label = "Text"
            let style = NSMutableParagraphStyle()
            style.lineBreakMode = .byWordWrapping
            style.lineSpacing = 3
            (String(s.prefix(600)) as NSString).draw(with:box,options:[.usesLineFragmentOrigin,.truncatesLastVisibleLine],attributes:[.font:NSFont.systemFont(ofSize:14),.foregroundColor:NSColor.labelColor,.paragraphStyle:style])
        case .picture(let image):
            let size = image.size
            guard size.width > 0,size.height > 0 else{return}
            let scale = min(box.width/size.width,box.height/size.height)
            let w = size.width*scale, h = size.height*scale
            image.draw(in:NSRect(x:box.midX-w/2,y:box.midY-h/2,width:w,height:h),from:.zero,operation:.sourceOver,fraction:1,respectFlipped:true,hints:nil)
            label = "Image"
        }
        (label as NSString).draw(at:NSPoint(x:14,y:12),withAttributes:[.font:NSFont.systemFont(ofSize:12,weight:.semibold),.foregroundColor:NSColor.secondaryLabelColor])
        if hover { ("Copy" as NSString).draw(at:NSPoint(x:bounds.width-48,y:12),withAttributes:[.font:NSFont.boldSystemFont(ofSize:12),.foregroundColor:NSColor.controlAccentColor]) }
    }
}
final class SelectorWindow:NSWindow {
    override var canBecomeKey:Bool { true }
}
final class RegionView:NSView {
    var start = CGPoint.zero
    var area = CGRect.zero
    var finish:((CGRect?)->Void)?
    override var acceptsFirstResponder:Bool { true }
    override func resetCursorRects(){ addCursorRect(bounds,cursor:.crosshair) }
    override func draw(_ dirtyRect:NSRect) {
        NSColor.black.withAlphaComponent(0.28).setFill()
        bounds.fill(using:.copy)
        NSColor.black.withAlphaComponent(0.001).setFill()
        area.fill(using:.copy)
        NSColor.white.setStroke()
        NSBezierPath(rect:area).stroke()
    }
    override func mouseDown(with e:NSEvent){ start = e.locationInWindow }
    override func mouseDragged(with e:NSEvent){
        let end = e.locationInWindow
        area = CGRect(x:start.x,y:start.y,width:end.x-start.x,height:end.y-start.y).standardized.intersection(bounds)
        needsDisplay = true
    }
    override func mouseUp(with e:NSEvent){
        mouseDragged(with:e)
        finish?(area.width >= 2 && area.height >= 2 ? window?.convertToScreen(area.integral) : nil)
    }
    override func cancelOperation(_ sender:Any?){ finish?(nil) }
    override func rightMouseDown(with e:NSEvent){ finish?(nil) }
}
class Shelf:NSObject,NSApplicationDelegate {
    let status = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
    var history = [(UUID,Clip)]()
    var count = board.changeCount
    var paused = false
    var capturing = false
    var window:NSWindow?
    var key:EventHotKeyRef?
    var listKey:EventHotKeyRef?
    var alternate:Bool { UserDefaults.standard.bool(forKey:"alternate") }
    func applicationDidFinishLaunching(_ notification:Notification) {
        if CommandLine.arguments.contains("--check-capture"){ checkCapture();return }
        status.button?.image = NSImage(systemSymbolName:"clipboard",accessibilityDescription:"SnipShelf")
        status.button?.target = self
        status.button?.action = #selector(show)
        var spec = EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(),{_,event,_ in
            var id = EventHotKeyID()
            GetEventParameter(event,UInt32(kEventParamDirectObject),UInt32(typeEventHotKeyID),nil,MemoryLayout<EventHotKeyID>.size,nil,&id)
            let action = id.id
            DispatchQueue.main.async { if action == 1 { shelf.capture() } else { shelf.show() } }
            return noErr
        },1,&spec,nil,nil)
        bind()
        RegisterEventHotKey(UInt32(kVK_ANSI_V),UInt32(cmdKey|shiftKey),EventHotKeyID(signature:12345,id:2),GetApplicationEventTarget(),0,&listKey)
        Timer.scheduledTimer(withTimeInterval:0.45,repeats:true){_ in shelf.poll()}
    }
    func bind() {
        if let key { UnregisterEventHotKey(key) }
        key = nil
        RegisterEventHotKey(UInt32(kVK_ANSI_S),UInt32(cmdKey | (alternate ? shiftKey:0)),EventHotKeyID(signature:12345,id:1),GetApplicationEventTarget(),0,&key)
    }
    func add(_ c:Clip,_ id:UUID = UUID()) {
        defer {if pop.isShown {refresh()}}
        history.removeAll { $0.0 == id }
        if paused {return}
        if case .text(let s) = c {
            history.removeAll { if case .text(let old) = $0.1 { return old == s }; return false }
        }
        history.insert((id,c),at:0)
        while history.count > 30 || history.reduce(0,{$0+$1.1.cost}) > 160_000_000 { history.removeLast() }
    }
    func poll() {
        guard count != board.changeCount else{return}
        count = board.changeCount
        guard !paused,let types = board.types,
              !types.contains(where:{["org.nspasteboard.ConcealedType","org.nspasteboard.TransientType","org.nspasteboard.AutoGeneratedType","com.agilebits.onepassword"].contains($0.rawValue)}) else{return}
        if types.contains(.fileURL) {return}
        if (types.contains(.png) || types.contains(.tiff)),let image = NSImage(pasteboard:board) {add(.picture(image))}
        else if let s = board.string(forType:.string),!s.isEmpty {add(.text(s))}
    }
    let pop = NSPopover()
    let grid = GridView()
    let scroll = NSScrollView(frame:NSRect(x:0,y:8,width:552,height:410))
    let heading = NSTextField(labelWithString:"Clipboard")
    @objc func show() {
        if pop.isShown {pop.performClose(nil);return}
        guard let b = status.button else{return}
        poll()
        let vc = pop.contentViewController ?? NSViewController()
        if !vc.isViewLoaded { vc.view = NSView(frame:NSRect(x:0,y:0,width:552,height:478)) }
        heading.font = .systemFont(ofSize:19,weight:.bold)
        heading.frame = NSRect(x:18,y:434,width:270,height:28)
        let snip = NSButton(title:"New Snip",image:NSImage(systemSymbolName:"scissors",accessibilityDescription:nil)!,target:self,action:#selector(capture))
        snip.frame = NSRect(x:368,y:430,width:116,height:34)
        snip.bezelStyle = .rounded
        snip.toolTip = key == nil ? "Shortcut unavailable" : alternate ? "⇧⌘S":"⌘S"
        let options = NSButton(image:NSImage(systemSymbolName:"ellipsis.circle",accessibilityDescription:"Options")!,target:self,action:#selector(settings(_:)))
        options.frame = NSRect(x:490,y:430,width:44,height:34)
        options.isBordered = false
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.documentView = grid
        for v in [heading,snip,options,scroll] {vc.view.addSubview(v)}
        refresh()
        scroll.contentView.scroll(to:.zero)
        if pop.contentViewController == nil { pop.contentViewController = vc }
        pop.behavior = .transient
        pop.show(relativeTo:b.bounds,of:b,preferredEdge:.minY)
    }
    func refresh() {
        heading.stringValue = paused ? "Clipboard · Paused" : "Clipboard · \(history.count)"
        grid.subviews.forEach{$0.removeFromSuperview()}
        grid.frame = NSRect(x:0,y:0,width:530,height:max(410,((history.count+1)/2)*184))
        if history.isEmpty {
            let empty = NSTextField(labelWithString:paused ? "History is paused" : "Copy text or an image to see it here.")
            empty.alignment = .center
            empty.textColor = .secondaryLabelColor
            empty.frame = NSRect(x:0,y:180,width:530,height:28)
            grid.addSubview(empty)
        }
        for (n,entry) in history.enumerated() {
            let card = ClipCard(frame:NSRect(x:16+(n%2)*264,y:4+(n/2)*184,width:252,height:172))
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
    @objc func settings(_ button:NSButton) {
        let menu = NSMenu()
        func item(_ title:String,_ action:Selector) {
            menu.addItem(withTitle:title,action:action,keyEquivalent:"").target = self
        }
        item(paused ? "Resume History":"Pause History",#selector(toggle))
        item("Clear History",#selector(clear))
        menu.addItem(.separator())
        item(alternate ? "Use ⌘S for Snips":"Restore Save · Use ⇧⌘S for Snips",#selector(swap))
        item("Quit SnipShelf",#selector(quit))
        menu.popUp(positioning:nil,at:NSPoint(x:0,y:button.bounds.height),in:button)
    }
    @objc func choose(_ sender:ClipCard) {
        guard let index = history.firstIndex(where:{$0.0 == sender.identifierKey}) else{return}
        pop.performClose(nil)
        let entry = history.remove(at:index)
        entry.1.write()
        count = board.changeCount
        history.insert(entry,at:0)
    }
    @objc func clear(){history.removeAll();refresh()}
    @objc func toggle(){paused.toggle();count = board.changeCount;refresh()}
    @objc func swap(){UserDefaults.standard.set(!alternate,forKey:"alternate");bind();pop.performClose(nil)}
    @objc func quit(){NSApp.terminate(nil)}
    var overlays = [NSWindow]()
    func permissionHelp(){
        let alert = NSAlert()
        alert.messageText = "SnipShelf needs screen recording access"
        alert.informativeText = "Enable this copy of SnipShelf in Screen & System Audio Recording, then quit and reopen it. If an older copy is listed, remove that entry first."
        alert.addButton(withTitle:"Open Settings")
        alert.addButton(withTitle:"Cancel")
        NSApp.activate(ignoringOtherApps:true)
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
        }
    }
    @objc func capture(){
        guard !capturing else{return}
        capturing = true
        pop.performClose(nil)
        if !CGPreflightScreenCaptureAccess() {
            defer { capturing = false }
            if !UserDefaults.standard.bool(forKey:"requestedScreenKit") {
                UserDefaults.standard.set(true,forKey:"requestedScreenKit")
                _ = CGRequestScreenCaptureAccess()
            } else {permissionHelp()}
            return
        }
        window?.orderOut(nil)
        NSApp.activate(ignoringOtherApps:true)
        for screen in NSScreen.screens {
            let w = SelectorWindow(contentRect:screen.frame,styleMask:.borderless,backing:.buffered,defer:false)
            w.level = .screenSaver
            w.isOpaque = false
            w.backgroundColor = .clear
            w.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
            let view = RegionView(frame:CGRect(origin:.zero,size:screen.frame.size))
            view.finish = { [weak self] rect in self?.selected(rect) }
            w.contentView = view
            overlays.append(w)
            w.makeKeyAndOrderFront(nil)
            w.makeFirstResponder(view)
        }
    }
    func selected(_ rect:CGRect?){
        guard !overlays.isEmpty else{return}
        overlays.forEach{$0.orderOut(nil)}
        overlays.removeAll()
        guard let rect,let top = NSScreen.screens.first?.frame.maxY else {capturing = false;return}
        let region = CGRect(x:rect.minX,y:top-rect.maxY,width:rect.width,height:rect.height)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.12){
            SCScreenshotManager.captureImage(in:region){ image,error in
                DispatchQueue.main.async {
                    self.capturing = false
                    if let image {self.edit(NSImage(cgImage:image,size:rect.size))}
                    else if let error {NSApp.presentError(error)}
                }
            }
        }
    }
    func checkCapture(_ remaining:Int = 2){
        guard CGPreflightScreenCaptureAccess() else {print("Access not granted");exit(2)}
        SCScreenshotManager.captureImage(in:CGRect(x:0,y:0,width:2,height:2)){ image,error in
            guard image != nil else {print(error?.localizedDescription ?? "Failed");exit(3)}
            DispatchQueue.main.async {
                if remaining > 1 {self.checkCapture(remaining-1)}
                else {print("Two captures succeeded");exit(0)}
            }
        }
    }
    func edit(_ image:NSImage) {
        let canvas = Canvas()
        canvas.base = image
        let id = UUID()
        canvas.changed = { [weak self] img in
            let clip = Clip.picture(img)
            clip.write()
            self?.count = board.changeCount
            self?.add(clip,id)
        }
        canvas.publish()
        let w = NSWindow(contentRect:NSRect(x:0,y:0,width:860,height:560),styleMask:[.titled,.closable,.resizable,.miniaturizable],backing:.buffered,defer:false)
        w.isReleasedWhenClosed = false
        w.title = "SnipShelf   ·   Edits copy automatically"
        w.contentMinSize = NSSize(width:600,height:240)
        let labels = ["Pen","Arrow","Box","Highlight","Text"]
        let icons = zip(["pencil","arrow.up.right","rectangle","highlighter","textformat"],labels).map { NSImage(systemSymbolName:$0.0,accessibilityDescription:$0.1)! }
        let tools = NSSegmentedControl(images:icons,trackingMode:.selectOne,target:self,action:#selector(selectTool(_:)))
        for i in labels.indices {
            tools.setToolTip(labels[i],forSegment:i)
            tools.setWidth(44,forSegment:i)
        }
        tools.controlSize = .large
        tools.selectedSegment = 0
        let color = NSColorWell()
        color.color = canvas.ink
        color.target = self
        color.action = #selector(tint(_:))
        color.widthAnchor.constraint(equalToConstant:48).isActive = true
        let undo = NSButton(image:NSImage(systemSymbolName:"arrow.uturn.backward",accessibilityDescription:"Undo")!,target:self,action:#selector(back))
        undo.toolTip = "Undo"
        undo.controlSize = .large
        undo.keyEquivalent = "z"
        undo.keyEquivalentModifierMask = .command
        let done = NSButton(image:NSImage(systemSymbolName:"checkmark.circle.fill",accessibilityDescription:"Done")!,target:self,action:#selector(close))
        done.toolTip = "Done"
        done.controlSize = .large
        done.keyEquivalent = "\r"
        let bar = NSStackView(views:[tools,color,undo,done])
        let root = w.contentView!
        for v in [canvas,bar] {v.translatesAutoresizingMaskIntoConstraints = false;root.addSubview(v)}
        NSLayoutConstraint.activate([bar.centerXAnchor.constraint(equalTo:root.centerXAnchor),bar.topAnchor.constraint(equalTo:root.topAnchor,constant:12),canvas.topAnchor.constraint(equalTo:bar.bottomAnchor,constant:12),canvas.leadingAnchor.constraint(equalTo:root.leadingAnchor,constant:12),canvas.trailingAnchor.constraint(equalTo:root.trailingAnchor,constant:-12),canvas.bottomAnchor.constraint(equalTo:root.bottomAnchor,constant:-12)])
        window = w
        w.center()
        NSApp.activate(ignoringOtherApps:true)
        w.makeKeyAndOrderFront(nil)
    }
    var canvas:Canvas? {window?.contentView?.subviews.first as? Canvas}
    @objc func selectTool(_ s:NSSegmentedControl){canvas?.tool = s.selectedSegment}
    @objc func tint(_ s:NSColorWell){canvas?.ink = s.color}
    @objc func back(){if let c = canvas,!c.marks.isEmpty {c.marks.removeLast();c.publish()}}
    @objc func close(){window?.close();window = nil}
}
let app = NSApplication.shared
let shelf = Shelf()
app.delegate = shelf
app.run()
