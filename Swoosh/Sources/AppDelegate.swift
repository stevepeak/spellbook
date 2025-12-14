import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    var overlayWindow: OverlayWindow?
    var escapeMonitor: Any?
    var isEscapeHeld = false
    var statusItem: NSStatusItem?
    var aboutWindow: NSWindow?
    var gestureInputWindow: GestureInputWindow?
    var spellListWindow: SpellListWindow?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Setup main application menu bar
        setupMainMenu()
        
        // Create status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.title = "🪄"
        }
        
        // Create status bar menu
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Hold ESC to activate magic wand", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "📖 Spell Book", action: #selector(showSpellBook), keyEquivalent: "b"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "About Swoosh", action: #selector(showAbout), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit Swoosh", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem?.menu = menu
        
        // Request accessibility permissions
        requestAccessibilityPermissions()
        
        // Setup global escape key monitoring
        setupEscapeMonitor()
        
        print("✨ Swoosh is running! Hold ESC and click-drag to create magic!")
    }
    
    func requestAccessibilityPermissions() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options)
        
        if !accessEnabled {
            print("⚠️  Please enable Accessibility permissions for Swoosh in System Preferences > Security & Privacy > Privacy > Accessibility")
        }
    }
    
    func setupEscapeMonitor() {
        // Monitor key down
        NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { _ in
            // Reserved for future modifier key handling
        }
        
        // Local monitor for key events when app is active
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            // Don't intercept ESC if gesture input window is visible
            if self?.gestureInputWindow != nil {
                return event
            }
            
            if event.keyCode == 53 { // ESC key
                if event.type == .keyDown && !(self?.isEscapeHeld ?? false) {
                    self?.activateMagicMode()
                } else if event.type == .keyUp {
                    self?.deactivateMagicMode()
                }
                return nil // Consume the event
            }
            return event
        }
        
        // Global monitor for escape key
        escapeMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            if event.keyCode == 53 { // ESC key
                if event.type == .keyDown && !(self?.isEscapeHeld ?? false) {
                    self?.activateMagicMode()
                } else if event.type == .keyUp {
                    self?.deactivateMagicMode()
                }
            }
        }
    }
    
    func activateMagicMode() {
        guard !isEscapeHeld else { return }
        isEscapeHeld = true
        
        DispatchQueue.main.async { [weak self] in
            self?.showOverlay()
        }
    }
    
    func deactivateMagicMode() {
        guard isEscapeHeld else { return }
        isEscapeHeld = false
        
        DispatchQueue.main.async { [weak self] in
            self?.hideOverlay()
        }
    }
    
    func showOverlay() {
        if overlayWindow == nil {
            overlayWindow = OverlayWindow()
        }
        
        // Set up gesture complete callback
        overlayWindow?.sparkleView.onGestureComplete = { [weak self] points in
            self?.handleGestureComplete(points: points)
        }
        
        overlayWindow?.showOverlay()
    }
    
    func handleGestureComplete(points: [NSPoint]) {
        // Deactivate magic mode first
        deactivateMagicMode()
        
        // Show the gesture input window after a short delay to let sparkles settle
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.showGestureInputWindow(with: points)
        }
    }
    
    func showGestureInputWindow(with points: [NSPoint]) {
        // Always create a new window for each gesture
        gestureInputWindow = GestureInputWindow(gesturePoints: points)
        
        gestureInputWindow?.onSave = { _ in
            print("✨ Spell saved!")
            // Don't nil out here - onViewSpells will be called right after
        }
        
        gestureInputWindow?.onCancel = { [weak self] in
            print("Gesture cancelled")
            self?.gestureInputWindow = nil
        }
        
        gestureInputWindow?.onViewSpells = { [weak self] in
            self?.gestureInputWindow = nil
            self?.showSpellBook()
        }
        
        // Use the focusTextView method which handles activation properly
        gestureInputWindow?.focusTextView()
    }
    
    @objc func showSpellBook() {
        if spellListWindow == nil {
            spellListWindow = SpellListWindow()
        }
        spellListWindow?.showWindow()
    }
    
    func hideOverlay() {
        overlayWindow?.hideOverlay()
    }
    
    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
    
    @objc func showAbout() {
        if aboutWindow == nil {
            aboutWindow = createAboutWindow()
        }
        aboutWindow?.center()
        aboutWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func setupMainMenu() {
        let mainMenu = NSMenu()
        
        // Application menu (Swoosh)
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "About Swoosh", action: #selector(showAbout), keyEquivalent: ""))
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(NSMenuItem(title: "Spell Book", action: #selector(showSpellBook), keyEquivalent: "b"))
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(NSMenuItem(title: "Quit Swoosh", action: #selector(quitApp), keyEquivalent: "q"))
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)
        
        NSApplication.shared.mainMenu = mainMenu
    }
    
    func createAboutWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 280),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "About Swoosh"
        window.isReleasedWhenClosed = false
        
        let contentView = NSView(frame: window.contentView!.bounds)
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        
        // Wand emoji
        let wandLabel = NSTextField(labelWithString: "🪄")
        wandLabel.font = NSFont.systemFont(ofSize: 64)
        wandLabel.alignment = .center
        wandLabel.frame = NSRect(x: 0, y: 180, width: 360, height: 80)
        contentView.addSubview(wandLabel)
        
        // App name
        let nameLabel = NSTextField(labelWithString: "Swoosh")
        nameLabel.font = NSFont.boldSystemFont(ofSize: 24)
        nameLabel.alignment = .center
        nameLabel.textColor = .labelColor
        nameLabel.frame = NSRect(x: 0, y: 145, width: 360, height: 35)
        contentView.addSubview(nameLabel)
        
        // Version
        let versionLabel = NSTextField(labelWithString: "Version 1.0")
        versionLabel.font = NSFont.systemFont(ofSize: 12)
        versionLabel.alignment = .center
        versionLabel.textColor = .secondaryLabelColor
        versionLabel.frame = NSRect(x: 0, y: 125, width: 360, height: 20)
        contentView.addSubview(versionLabel)
        
        // Description
        let descLabel = NSTextField(labelWithString: "Create magical sparkles on your screen!\n\nHold ESC to activate the magic wand,\nthen click and drag to create pixie dust.")
        descLabel.font = NSFont.systemFont(ofSize: 13)
        descLabel.alignment = .center
        descLabel.textColor = .labelColor
        descLabel.lineBreakMode = .byWordWrapping
        descLabel.maximumNumberOfLines = 4
        descLabel.frame = NSRect(x: 20, y: 40, width: 320, height: 80)
        contentView.addSubview(descLabel)
        
        // Copyright
        let copyrightLabel = NSTextField(labelWithString: "✨ Made with magic ✨")
        copyrightLabel.font = NSFont.systemFont(ofSize: 11)
        copyrightLabel.alignment = .center
        copyrightLabel.textColor = .tertiaryLabelColor
        copyrightLabel.frame = NSRect(x: 0, y: 15, width: 360, height: 20)
        contentView.addSubview(copyrightLabel)
        
        window.contentView = contentView
        return window
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        if let monitor = escapeMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}

