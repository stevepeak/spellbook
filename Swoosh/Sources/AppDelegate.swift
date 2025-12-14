import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    var overlayWindow: OverlayWindow?
    var escapeMonitor: Any?
    var isEscapeHeld = false
    var statusItem: NSStatusItem?
    var aboutWindow: NSWindow?
    var spellListWindow: SpellListWindow?
    var matchingIndicatorWindow: NSWindow?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Set as accessory app (menu bar only, no dock icon)
        NSApp.setActivationPolicy(.accessory)
        
        // Setup main application menu bar
        setupMainMenu()
        
        // Create status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.title = "🪄"
        }
        
        // Create status bar menu
        let menu = NSMenu()
        
        // Spellbook
        menu.addItem(NSMenuItem(title: "Spellbook", action: #selector(showSpellBook), keyEquivalent: "b"))
        
        menu.addItem(NSMenuItem.separator())
        
        // Check for updates (disabled)
        let checkUpdatesItem = NSMenuItem(title: "Check for Updates...", action: nil, keyEquivalent: "")
        checkUpdatesItem.isEnabled = false
        menu.addItem(checkUpdatesItem)
        
        // Help (disabled)
        let helpItem = NSMenuItem(title: "Help", action: nil, keyEquivalent: "")
        helpItem.isEnabled = false
        menu.addItem(helpItem)
        
        // Share (disabled)
        let shareItem = NSMenuItem(title: "Share", action: nil, keyEquivalent: "")
        shareItem.isEnabled = false
        menu.addItem(shareItem)
        
        // Give Feedback (disabled)
        let feedbackItem = NSMenuItem(title: "Give Feedback", action: nil, keyEquivalent: "")
        feedbackItem.isEnabled = false
        menu.addItem(feedbackItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit Spellbook
        menu.addItem(NSMenuItem(title: "Quit Spellbook", action: #selector(quitApp), keyEquivalent: "q"))
        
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
            // Don't intercept ESC if spell list window is visible
            if self?.spellListWindow?.isVisible == true {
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
        
        print("🪄 Gesture completed with \(points.count) points")
        
        // Show matching indicator immediately
        showMatchingIndicator()
        
        // Check if this gesture matches an existing spell
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self = self else { return }
            
            let matchedSpell = GestureRecognizer.findMatchingSpell(for: points)
            
            // Hide the matching indicator
            self.hideMatchingIndicator()
            
            if let spell = matchedSpell {
                // Spell matched! Show notification
                print("🎯 Matched spell: \(spell.name)")
                self.showSpellMatchedNotification(spell: spell)
            } else {
                // No match - ALWAYS show spell book for new spell creation
                print("📝 No match - opening spell editor")
                self.showSpellBookWithNewSpell(gesturePoints: points)
            }
        }
    }
    
    func showSpellMatchedNotification(spell: Spell) {
        let spellName = spell.name.isEmpty ? "Untitled Spell" : spell.name
        
        // Create a floating notification window
        let notificationWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 350, height: 100),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        notificationWindow.backgroundColor = .clear
        notificationWindow.isOpaque = false
        notificationWindow.level = .floating
        notificationWindow.hasShadow = true
        
        // Create content view
        let contentView = NSView(frame: notificationWindow.contentView!.bounds)
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor(white: 0.1, alpha: 0.95).cgColor
        contentView.layer?.cornerRadius = 16
        contentView.layer?.borderWidth = 2
        contentView.layer?.borderColor = NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 0.8).cgColor
        
        // Magic wand emoji
        let emojiLabel = NSTextField(labelWithString: "🪄")
        emojiLabel.font = NSFont.systemFont(ofSize: 32)
        emojiLabel.frame = NSRect(x: 20, y: 30, width: 50, height: 40)
        contentView.addSubview(emojiLabel)
        
        // Title
        let titleLabel = NSTextField(labelWithString: "Spell Matched!")
        titleLabel.font = NSFont.systemFont(ofSize: 18, weight: .bold)
        titleLabel.textColor = NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1.0)
        titleLabel.frame = NSRect(x: 75, y: 55, width: 250, height: 25)
        contentView.addSubview(titleLabel)
        
        // Spell name
        let nameLabel = NSTextField(labelWithString: spellName)
        nameLabel.font = NSFont.systemFont(ofSize: 14)
        nameLabel.textColor = .white
        nameLabel.frame = NSRect(x: 75, y: 30, width: 250, height: 20)
        contentView.addSubview(nameLabel)
        
        notificationWindow.contentView = contentView
        
        // Position at top center of screen
        if let screen = NSScreen.main {
            let screenFrame = screen.visibleFrame
            let x = screenFrame.midX - 175
            let y = screenFrame.maxY - 130
            notificationWindow.setFrameOrigin(NSPoint(x: x, y: y))
        }
        
        // Show with animation
        notificationWindow.alphaValue = 0
        notificationWindow.orderFront(nil)
        
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            notificationWindow.animator().alphaValue = 1
        }
        
        // Auto-dismiss after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.3
                notificationWindow.animator().alphaValue = 0
            }, completionHandler: {
                notificationWindow.orderOut(nil)
            })
        }
        
        print("✨ Spell matched: \(spellName)")
    }
    
    func showSpellBookWithNewSpell(gesturePoints: [NSPoint]) {
        print("📖 Opening spell book with new spell...")
        
        // Always create a fresh window to avoid state issues
        spellListWindow = SpellListWindow()
        
        spellListWindow?.onNewSpellSaved = {
            print("✨ Spell saved!")
        }
        
        spellListWindow?.onNewSpellCancelled = {
            print("New spell cancelled")
        }
        
        spellListWindow?.showWindowWithNewSpell(gesturePoints: gesturePoints)
        print("📖 Spell book window shown")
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
    
    func showMatchingIndicator() {
        // Create a simple "matching..." indicator window
        if matchingIndicatorWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 200, height: 60),
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.backgroundColor = .clear
            window.isOpaque = false
            window.level = .floating
            window.hasShadow = true
            
            let contentView = NSView(frame: window.contentView!.bounds)
            contentView.wantsLayer = true
            contentView.layer?.backgroundColor = NSColor(white: 0.1, alpha: 0.9).cgColor
            contentView.layer?.cornerRadius = 12
            
            let label = NSTextField(labelWithString: "🔮 Matching...")
            label.font = NSFont.systemFont(ofSize: 16, weight: .medium)
            label.textColor = .white
            label.alignment = .center
            label.frame = NSRect(x: 0, y: 15, width: 200, height: 30)
            contentView.addSubview(label)
            
            window.contentView = contentView
            matchingIndicatorWindow = window
        }
        
        // Position at top center
        if let screen = NSScreen.main {
            let screenFrame = screen.visibleFrame
            let x = screenFrame.midX - 100
            let y = screenFrame.maxY - 100
            matchingIndicatorWindow?.setFrameOrigin(NSPoint(x: x, y: y))
        }
        
        matchingIndicatorWindow?.alphaValue = 1
        matchingIndicatorWindow?.orderFront(nil)
    }
    
    func hideMatchingIndicator() {
        matchingIndicatorWindow?.orderOut(nil)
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
        
        // Application menu (Spellbook)
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: "Spellbook")
        
        appMenu.addItem(NSMenuItem(title: "Spellbook", action: #selector(showSpellBook), keyEquivalent: "b"))
        appMenu.addItem(NSMenuItem.separator())
        
        // Check for updates (disabled)
        let checkUpdatesItem = NSMenuItem(title: "Check for Updates...", action: nil, keyEquivalent: "")
        checkUpdatesItem.isEnabled = false
        appMenu.addItem(checkUpdatesItem)
        
        // Help (disabled)
        let helpItem = NSMenuItem(title: "Help", action: nil, keyEquivalent: "")
        helpItem.isEnabled = false
        appMenu.addItem(helpItem)
        
        // Share (disabled)
        let shareItem = NSMenuItem(title: "Share", action: nil, keyEquivalent: "")
        shareItem.isEnabled = false
        appMenu.addItem(shareItem)
        
        // Give Feedback (disabled)
        let feedbackItem = NSMenuItem(title: "Give Feedback", action: nil, keyEquivalent: "")
        feedbackItem.isEnabled = false
        appMenu.addItem(feedbackItem)
        
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(NSMenuItem(title: "Quit Spellbook", action: #selector(quitApp), keyEquivalent: "q"))
        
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

