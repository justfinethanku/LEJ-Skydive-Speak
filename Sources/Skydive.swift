import AppKit

final class Controller: NSObject, NSApplicationDelegate {
  let window = NSWindow(
    contentRect: NSMakeRect(0, 0, 428, 88), styleMask: [.titled, .closable, .miniaturizable],
    backing: .buffered, defer: false)
  let message = NSTextField(frame: NSMakeRect(12, 43, 313, 32))
  let status = NSTextField(labelWithString: "Ready")
  let stop = NSButton(title: "Stop", target: nil, action: nil)
  var playback: Process?

  func applicationDidFinishLaunching(_ notification: Notification) {
    let menu = NSMenu()
    let main = NSMenu()
    menu.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = main
    main.addItem(
      withTitle: "Hide Skydive Speak", action: #selector(NSWindow.performClose(_:)),
      keyEquivalent: "w")
    main.addItem(
      withTitle: "Quit Skydive Speak", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    let edit = NSMenu(title: "Edit")
    menu.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
    for (title, key, selector) in [
      ("Cut", "x", "cut:"), ("Copy", "c", "copy:"), ("Paste", "v", "paste:"),
      ("Select All", "a", "selectAll:"),
    ] {
      edit.addItem(withTitle: title, action: NSSelectorFromString(selector), keyEquivalent: key)
    }
    NSApp.mainMenu = menu
    window.title = "Skydive Speak"
    window.isReleasedWhenClosed = false
    message.placeholderString = "Type or paste a message"
    message.setAccessibilityLabel("Message")
    message.controlSize = .large
    message.font = .systemFont(ofSize: 17)
    message.usesSingleLineMode = true
    message.target = self
    message.action = #selector(speak)
    window.appearance = NSAppearance(named: .darkAqua)
    window.titlebarAppearsTransparent = true
    window.backgroundColor = NSColor(srgbRed: 0.07, green: 0.09, blue: 0.16, alpha: 1)
    let panel = NSView(frame: NSMakeRect(0, 0, 428, 88))
    panel.autoresizingMask = [.minYMargin]
    window.contentView?.addSubview(panel)
    message.bezelStyle = .roundedBezel
    message.font = .systemFont(ofSize: 15)
    status.frame = NSMakeRect(189, 13, 81, 17)
    status.alignment = .center
    status.font = .systemFont(ofSize: 11, weight: .medium)
    status.textColor = mint
    stop.target = self
    stop.action = #selector(cancel)
    stop.isEnabled = false
    stop.frame = NSMakeRect(270, 7, 60, 28)
    stop.keyEquivalent = "\u{1b}"
    let button = NSButton(title: " Speak", target: self, action: #selector(speak))
    button.frame = NSMakeRect(332, 42, 86, 34)
    button.controlSize = .large
    button.bezelColor = NSColor(srgbRed: 0.32, green: 0.26, blue: 0.93, alpha: 1)
    button.image = NSImage(systemSymbolName: "waveform", accessibilityDescription: nil)
    button.imagePosition = .imageLeading
    button.keyEquivalent = "\r"
    toggle.frame = NSMakeRect(332, 7, 86, 28)
    toggle.isBordered = false
    toggle.contentTintColor = mint
    toggle.font = .systemFont(ofSize: 12, weight: .semibold)
    toggle.target = self
    toggle.action = #selector(fold)
    toggle.imagePosition = .imageTrailing
    toggle.image = NSImage(systemSymbolName: "chevron.down", accessibilityDescription: nil)
    voice.setAccessibilityLabel("Voice")
    voice.toolTip = "Choose a voice for the next message"
    voice.target = self
    voice.action = #selector(selectVoice)
    loadVoices()
    for view in [message, status, stop, button, voice, toggle] as [NSView] {
      panel.addSubview(view)
    }
    scroll.frame = NSMakeRect(12, 12, 404, 216)
    scroll.hasVerticalScroller = true
    scroll.drawsBackground = false
    scroll.isHidden = true
    logView.drawsBackground = false
    logView.isEditable = false
    logView.textContainerInset = NSSize(width: 3, height: 7)
    logView.setAccessibilityLabel("Output history")
    logView.textColor = .secondaryLabelColor
    logView.font = .systemFont(ofSize: 14)
    logView.string = "Messages you speak will appear here until you quit."
    scroll.documentView = logView
    window.contentView?.addSubview(scroll, positioned: .below, relativeTo: panel)
    window.level = .floating
    window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    setupTray()
    showPanel()
    if CommandLine.arguments.contains("--test-menu") {
      DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.checkMenu(0) }
    }
  }

  // Exercise the actual status button on a running desktop.
  func checkMenu(_ step: Int) {
    guard let button = tray.button, let host = button.window, let screen = host.screen else {
      exit(1)
    }
    let visible =
      tray.isVisible && host.isVisible && host.occlusionState.contains(.visible)
      && !button.isHiddenOrHasHiddenAncestor && button.image != nil
      && screen.frame.contains(host.frame)
    guard let image = button.image, !image.isTemplate, let data = image.tiffRepresentation,
      let pixels = NSBitmapImageRep(data: data),
      let color = (0..<pixels.pixelsWide).compactMap({
        pixels.colorAt(x: $0, y: pixels.pixelsHigh / 2)
      }).first(where: { $0.alphaComponent > 0.6 }),
      color.blueComponent > 0.9, color.redComponent < 0.3, color.alphaComponent > 0.5
    else { exit(4) }
    print(color)
    print(
      tray.isVisible, host.isVisible, button.isHiddenOrHasHiddenAncestor, button.image as Any, step,
      "icon", visible, host.frame, "screen", screen.frame, "occlusion",
      host.occlusionState.rawValue, "panel", window.isVisible, "key", window.isKeyWindow)
    guard window.isVisible == (step % 2 == 0) else { exit(2) }
    if step == 2 { exit(visible ? 0 : 3) }
    button.performClick(nil)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.checkMenu(step + 1) }
  }

  lazy var tray: NSStatusItem = {
    UserDefaults.standard.register(defaults: ["NSStatusItem Preferred Position SkydiveSpeak": 240.0]
    )
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    item.autosaveName = "SkydiveSpeak"
    return item
  }()

  func setupTray() {
    guard let icon = tray.button else { return }
    guard let symbol = NSImage(systemSymbolName: "waveform", accessibilityDescription: nil) else {
      return
    }
    // Bake the blue into the image so the menu bar won't recolor it.
    let waveform = NSImage(size: symbol.size, flipped: false) { rect in
      symbol.draw(in: rect)
      NSColor(srgbRed: 0.12, green: 0.55, blue: 1, alpha: 1).setFill()
      rect.fill(using: .sourceAtop)
      return true
    }
    waveform.isTemplate = false
    waveform.accessibilityDescription = "Skydive Speak"
    icon.image = waveform
    icon.toolTip = "Skydive Speak • Right-click to quit"
    icon.target = self
    icon.action = #selector(clickTray)
    icon.sendAction(on: [.leftMouseUp, .rightMouseUp])
  }

  @objc func clickTray() {
    if NSApp.currentEvent?.type == .rightMouseUp
      || NSApp.currentEvent?.modifierFlags.contains(.control) == true
    {
      let menu = NSMenu()
      menu.addItem(withTitle: "Show Skydive Speak", action: #selector(showPanel), keyEquivalent: "")
        .target = self
      menu.addItem(.separator())
      menu.addItem(
        withTitle: "Quit Skydive Speak", action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "q"
      ).target = NSApp
      tray.menu = menu
      tray.button?.performClick(nil)
      tray.menu = nil
    } else if window.isVisible {
      window.orderOut(nil)
    } else {
      showPanel()
    }
  }

  @objc func showPanel() {
    if let anchor = tray.button?.window, let screen = anchor.screen {
      let safe = screen.visibleFrame
      let x = min(
        max(safe.minX + 4, anchor.frame.midX - window.frame.width / 2),
        safe.maxX - window.frame.width - 4)
      window.setFrameTopLeftPoint(NSPoint(x: x, y: safe.maxY - 4))
    } else {
      window.center()
    }
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
    window.makeFirstResponder(message)
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    showPanel()
    return true
  }

  let mint = NSColor(srgbRed: 0.38, green: 0.95, blue: 0.85, alpha: 1)
  let voice = NSPopUpButton(frame: NSMakeRect(10, 7, 178, 28))
  let toggle = NSButton(title: "History ", target: nil, action: nil)
  let scroll = NSScrollView()
  let logView = NSTextView(frame: NSMakeRect(0, 0, 404, 216))
  var count = 0
  var selectedVoice: String { voice.selectedItem?.representedObject as? String ?? "" }

  func loadVoices() {
    voice.addItem(withTitle: "System Voice")
    let task = Process()
    let pipe = Pipe()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/say")
    task.arguments = ["-v", "?"]
    task.standardOutput = pipe
    do { try task.run() } catch { return }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    task.waitUntilExit()
    var names = [(String, String)]()
    for line in String(decoding: data, as: UTF8.self).split(separator: "\n") {
      var parts = line.prefix { $0 != "#" }.split(whereSeparator: { $0.isWhitespace })
      guard let code = parts.popLast(), !parts.isEmpty else { continue }
      names.append((parts.joined(separator: " "), String(code)))
    }
    let preferred = UserDefaults.standard.string(forKey: "voice")
    func rank(_ entry: (String, String)) -> Int {
      if ["Samantha", "Daniel", "Karen", "Moira", "Tessa"].contains(entry.0) { return 0 }
      return entry.1.hasPrefix("en_") ? 1 : 2
    }
    var previous = -1
    for entry in names.sorted(by: { (rank($0), $0.0) < (rank($1), $1.0) }) {
      if previous != rank(entry) { voice.menu?.addItem(.separator()) }
      previous = rank(entry)
      let item = NSMenuItem(
        title: entry.0 + "  ·  " + entry.1.replacingOccurrences(of: "_", with: "-"), action: nil,
        keyEquivalent: "")
      item.representedObject = entry.0
      voice.menu?.addItem(item)
      if entry.0 == preferred { voice.select(item) }
    }
  }

  @objc func selectVoice() {
    UserDefaults.standard.set(selectedVoice, forKey: "voice")
    window.makeFirstResponder(message)
  }

  @objc func fold() {
    let opening = scroll.isHidden
    let change: CGFloat = opening ? 240 : -240
    var frame = window.frame
    frame.size.height += change
    frame.origin.y -= change
    if let bottom = window.screen?.visibleFrame.minY {
      frame.origin.y = max(bottom, frame.origin.y)
    }
    if !opening { window.makeFirstResponder(message) }
    scroll.isHidden = !opening
    toggle.image = NSImage(
      systemSymbolName: opening ? "chevron.up" : "chevron.down", accessibilityDescription: nil)
    window.setFrame(frame, display: true, animate: true)
  }

  func remember(_ text: String) {
    if count == 0 { logView.string = "" }
    count += 1
    toggle.title = "History \(count) "
    let time = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .short)
    let name = selectedVoice.isEmpty ? "System Voice" : selectedVoice
    let entry = NSMutableAttributedString(
      string: "\(time)   ·   \(name)\n",
      attributes: [.font: NSFont.systemFont(ofSize: 11, weight: .semibold), .foregroundColor: mint])
    entry.append(
      NSAttributedString(
        string: text + "\n\n",
        attributes: [.font: NSFont.systemFont(ofSize: 15), .foregroundColor: NSColor.white]))
    logView.textStorage?.insert(entry, at: 0)
    logView.scrollRangeToVisible(NSRange(location: 0, length: 0))
  }

  @objc func speak() {
    let text = message.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else {
      status.stringValue = "Enter text"
      return
    }
    cancel()
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/say")
    task.arguments = (selectedVoice.isEmpty ? [] : ["-v", selectedVoice]) + ["--", text]
    task.terminationHandler = { finished in
      DispatchQueue.main.async {
        guard self.playback === finished else { return }
        self.playback = nil
        self.stop.isEnabled = false
        self.status.stringValue = finished.terminationStatus == 0 ? "Finished" : "Speech failed"
      }
    }
    do {
      try task.run()
      playback = task
      remember(text)
      status.stringValue = "Speaking…"
      stop.isEnabled = true
      message.selectText(nil)
    } catch { status.stringValue = "Failed" }
  }

  @objc func cancel() {
    if let task = playback, task.isRunning { task.terminate() }
    playback = nil
    stop.isEnabled = false
    status.stringValue = "Stopped"
  }
  func applicationWillTerminate(_ notification: Notification) { cancel() }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = Controller()
app.delegate = controller
app.run()
