import Cocoa

let app = NSApplication.shared
let shelf = Shelf()
app.delegate = shelf
app.run()
