import Carbon
import Cocoa

extension Shelf {
  func registerShortcuts() {
    var spec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, _ in
        var id = EventHotKeyID()
        GetEventParameter(
          event, UInt32(kEventParamDirectObject), UInt32(typeEventHotKeyID), nil,
          MemoryLayout<EventHotKeyID>.size, nil, &id)
        let action = id.id
        DispatchQueue.main.async { if action == 1 { shelf.capture() } else { shelf.show() } }
        return noErr
      }, 1, &spec, nil, nil)
    bind()
    RegisterEventHotKey(
      UInt32(kVK_ANSI_V), UInt32(cmdKey | shiftKey), EventHotKeyID(signature: 12345, id: 2),
      GetApplicationEventTarget(), 0, &listKey)
  }
  func bind() {
    if let key { UnregisterEventHotKey(key) }
    key = nil
    RegisterEventHotKey(
      UInt32(kVK_ANSI_S), UInt32(cmdKey | (alternate ? shiftKey : 0)),
      EventHotKeyID(signature: 12345, id: 1), GetApplicationEventTarget(), 0, &key)
  }
  @objc func swap() {
    UserDefaults.standard.set(!alternate, forKey: "alternate")
    bind()
    pop.performClose(nil)
  }
}
