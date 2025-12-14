import Cocoa

// View that displays a recorded gesture path
class GesturePreviewView: NSView {
    var gesturePoints: [NSPoint] = [] {
        didSet {
            needsDisplay = true
        }
    }
    
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor(white: 0.08, alpha: 1.0).cgColor
        layer?.cornerRadius = 12
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        
        guard gesturePoints.count > 1 else { return }
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        
        // Calculate bounding box of gesture
        let minX = gesturePoints.map { $0.x }.min() ?? 0
        let maxX = gesturePoints.map { $0.x }.max() ?? 0
        let minY = gesturePoints.map { $0.y }.min() ?? 0
        let maxY = gesturePoints.map { $0.y }.max() ?? 0
        
        let gestureWidth = maxX - minX
        let gestureHeight = maxY - minY
        
        // Add padding
        let padding: CGFloat = 40
        let availableWidth = bounds.width - padding * 2
        let availableHeight = bounds.height - padding * 2
        
        // Calculate scale to fit
        let scaleX = gestureWidth > 0 ? availableWidth / gestureWidth : 1
        let scaleY = gestureHeight > 0 ? availableHeight / gestureHeight : 1
        let scale = min(scaleX, scaleY, 2.0) // Cap scale at 2x
        
        // Calculate offset to center
        let scaledWidth = gestureWidth * scale
        let scaledHeight = gestureHeight * scale
        let offsetX = (bounds.width - scaledWidth) / 2 - minX * scale
        let offsetY = (bounds.height - scaledHeight) / 2 - minY * scale
        
        // Draw gradient background glow
        let gradientColors = [
            NSColor(red: 0.4, green: 0.2, blue: 0.8, alpha: 0.3).cgColor,
            NSColor(red: 0.2, green: 0.1, blue: 0.4, alpha: 0.1).cgColor,
            NSColor.clear.cgColor
        ]
        
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                      colors: gradientColors as CFArray,
                                      locations: [0, 0.5, 1]) {
            let center = CGPoint(x: bounds.midX, y: bounds.midY)
            context.drawRadialGradient(gradient,
                                       startCenter: center,
                                       startRadius: 0,
                                       endCenter: center,
                                       endRadius: max(bounds.width, bounds.height) / 2,
                                       options: [])
        }
        
        // Create the path
        let path = CGMutablePath()
        
        for (index, point) in gesturePoints.enumerated() {
            let transformedPoint = CGPoint(
                x: point.x * scale + offsetX,
                y: point.y * scale + offsetY
            )
            
            if index == 0 {
                path.move(to: transformedPoint)
            } else {
                path.addLine(to: transformedPoint)
            }
        }
        
        // Draw glow effect (multiple strokes with decreasing opacity)
        let glowColors: [(color: NSColor, width: CGFloat)] = [
            (NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 0.1), 20),
            (NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 0.2), 12),
            (NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 0.4), 6),
        ]
        
        for (color, width) in glowColors {
            context.setStrokeColor(color.cgColor)
            context.setLineWidth(width)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.addPath(path)
            context.strokePath()
        }
        
        // Draw main stroke with gradient effect
        context.setStrokeColor(NSColor(red: 1.0, green: 0.9, blue: 0.5, alpha: 1.0).cgColor)
        context.setLineWidth(3)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.addPath(path)
        context.strokePath()
        
        // Draw start and end points
        if let firstPoint = gesturePoints.first, let lastPoint = gesturePoints.last {
            let startTransformed = CGPoint(
                x: firstPoint.x * scale + offsetX,
                y: firstPoint.y * scale + offsetY
            )
            let endTransformed = CGPoint(
                x: lastPoint.x * scale + offsetX,
                y: lastPoint.y * scale + offsetY
            )
            
            // Start point (green)
            context.setFillColor(NSColor(red: 0.4, green: 1.0, blue: 0.6, alpha: 1.0).cgColor)
            context.fillEllipse(in: CGRect(x: startTransformed.x - 6, y: startTransformed.y - 6, width: 12, height: 12))
            
            // End point (pink/coral)
            context.setFillColor(NSColor(red: 1.0, green: 0.5, blue: 0.6, alpha: 1.0).cgColor)
            context.fillEllipse(in: CGRect(x: endTransformed.x - 6, y: endTransformed.y - 6, width: 12, height: 12))
        }
    }
}

// Main window for gesture input
class GestureInputWindow: NSWindow {
    var gesturePreviewView: GesturePreviewView!
    var textView: NSTextView!
    var scrollView: NSScrollView!
    var nameField: NSTextField!
    var currentGesturePoints: [NSPoint] = []
    var onSave: ((String) -> Void)?
    var onCancel: (() -> Void)?
    var onViewSpells: (() -> Void)?
    
    init(gesturePoints: [NSPoint]) {
        self.currentGesturePoints = gesturePoints
        let windowWidth: CGFloat = 800
        let windowHeight: CGFloat = 500
        
        // Center on screen
        let screenRect = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let windowRect = NSRect(
            x: screenRect.midX - windowWidth / 2,
            y: screenRect.midY - windowHeight / 2,
            width: windowWidth,
            height: windowHeight
        )
        
        super.init(
            contentRect: windowRect,
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        
        self.title = "🪄 Gesture Recorded"
        self.isReleasedWhenClosed = false
        self.minSize = NSSize(width: 600, height: 400)
        
        // Ensure window is at a normal level and can receive input
        self.level = .normal
        self.isMovableByWindowBackground = false
        
        setupUI(gesturePoints: gesturePoints)
    }
    
    func setupUI(gesturePoints: [NSPoint]) {
        let contentView = NSView(frame: self.contentView!.bounds)
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor(white: 0.12, alpha: 1.0).cgColor
        
        let padding: CGFloat = 20
        let dividerX = contentView.bounds.width / 2
        
        // Left side - Gesture Preview
        let leftContainer = NSView(frame: NSRect(
            x: padding,
            y: padding + 50, // Leave room for buttons
            width: dividerX - padding * 1.5,
            height: contentView.bounds.height - padding * 2 - 50
        ))
        leftContainer.wantsLayer = true
        leftContainer.autoresizingMask = [.width, .height]
        
        // Label for gesture
        let gestureLabel = NSTextField(labelWithString: "Your Gesture")
        gestureLabel.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        gestureLabel.textColor = NSColor(white: 0.7, alpha: 1.0)
        gestureLabel.frame = NSRect(x: 0, y: leftContainer.bounds.height - 25, width: leftContainer.bounds.width, height: 20)
        gestureLabel.autoresizingMask = [.width, .minYMargin]
        leftContainer.addSubview(gestureLabel)
        
        // Gesture preview
        gesturePreviewView = GesturePreviewView(frame: NSRect(
            x: 0,
            y: 0,
            width: leftContainer.bounds.width,
            height: leftContainer.bounds.height - 30
        ))
        gesturePreviewView.autoresizingMask = [.width, .height]
        gesturePreviewView.gesturePoints = gesturePoints
        leftContainer.addSubview(gesturePreviewView)
        
        contentView.addSubview(leftContainer)
        
        // Spell name field at the top
        let nameLabel = NSTextField(labelWithString: "Spell Name")
        nameLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        nameLabel.textColor = NSColor(white: 0.5, alpha: 1.0)
        nameLabel.frame = NSRect(x: dividerX + padding / 2, y: contentView.bounds.height - padding - 16, width: 100, height: 16)
        nameLabel.autoresizingMask = [.minYMargin]
        contentView.addSubview(nameLabel)
        
        nameField = NSTextField()
        nameField.frame = NSRect(
            x: dividerX + padding / 2,
            y: contentView.bounds.height - padding - 48,
            width: dividerX - padding * 1.5,
            height: 28
        )
        nameField.font = NSFont.systemFont(ofSize: 14)
        nameField.textColor = .white
        nameField.backgroundColor = NSColor(white: 0.08, alpha: 1.0)
        nameField.isBordered = false
        nameField.focusRingType = .none
        nameField.wantsLayer = true
        nameField.layer?.cornerRadius = 6
        nameField.autoresizingMask = [.width, .minYMargin, .minXMargin]
        nameField.placeholderString = "Enter a name for this spell..."
        contentView.addSubview(nameField)
        
        // Right side - Text Input
        let rightContainer = NSView(frame: NSRect(
            x: dividerX + padding / 2,
            y: padding + 50,
            width: dividerX - padding * 1.5,
            height: contentView.bounds.height - padding * 2 - 100  // More room for name field
        ))
        rightContainer.wantsLayer = true
        rightContainer.autoresizingMask = [.width, .height, .minXMargin]
        
        // Label for text
        let textLabel = NSTextField(labelWithString: "Command / Action")
        textLabel.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        textLabel.textColor = NSColor(white: 0.7, alpha: 1.0)
        textLabel.frame = NSRect(x: 0, y: rightContainer.bounds.height - 25, width: rightContainer.bounds.width, height: 20)
        textLabel.autoresizingMask = [.width, .minYMargin]
        rightContainer.addSubview(textLabel)
        
        // Text view with scroll
        scrollView = NSScrollView(frame: NSRect(
            x: 0,
            y: 0,
            width: rightContainer.bounds.width,
            height: rightContainer.bounds.height - 30
        ))
        scrollView.autoresizingMask = [.width, .height]
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.wantsLayer = true
        scrollView.layer?.cornerRadius = 12
        scrollView.layer?.backgroundColor = NSColor(white: 0.08, alpha: 1.0).cgColor
        
        textView = NSTextView(frame: NSRect(
            x: 0,
            y: 0,
            width: scrollView.contentSize.width,
            height: scrollView.contentSize.height
        ))
        textView.minSize = NSSize(width: 0, height: scrollView.contentSize.height)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.containerSize = NSSize(width: scrollView.contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.textContainerInset = NSSize(width: 16, height: 16)
        
        // Style the text view
        textView.backgroundColor = NSColor(white: 0.08, alpha: 1.0)
        textView.textColor = NSColor.white
        textView.insertionPointColor = NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1.0)
        textView.font = NSFont.monospacedSystemFont(ofSize: 15, weight: .regular)
        textView.isRichText = false
        textView.allowsUndo = true
        
        // Make sure it's editable and selectable
        textView.isEditable = true
        textView.isSelectable = true
        
        // Placeholder-style initial text
        textView.string = ""
        
        scrollView.documentView = textView
        rightContainer.addSubview(scrollView)
        
        contentView.addSubview(rightContainer)
        
        // Divider line
        let divider = NSView(frame: NSRect(
            x: dividerX - 0.5,
            y: padding + 60,
            width: 1,
            height: contentView.bounds.height - padding * 2 - 70
        ))
        divider.wantsLayer = true
        divider.layer?.backgroundColor = NSColor(white: 0.25, alpha: 1.0).cgColor
        divider.autoresizingMask = [.height, .minXMargin, .maxXMargin]
        contentView.addSubview(divider)
        
        // Bottom buttons
        let buttonContainer = NSView(frame: NSRect(
            x: padding,
            y: padding,
            width: contentView.bounds.width - padding * 2,
            height: 40
        ))
        buttonContainer.autoresizingMask = [.width, .maxYMargin]
        
        // Cancel button
        let cancelButton = NSButton(frame: NSRect(x: 0, y: 5, width: 100, height: 30))
        cancelButton.title = "Cancel"
        cancelButton.bezelStyle = .rounded
        cancelButton.target = self
        cancelButton.action = #selector(cancelAction)
        cancelButton.keyEquivalent = "\u{1b}" // ESC key
        buttonContainer.addSubview(cancelButton)
        
        // View Spell Book button (centered)
        let spellBookButton = NSButton(frame: NSRect(x: (buttonContainer.bounds.width - 140) / 2, y: 5, width: 140, height: 30))
        spellBookButton.title = "📖 Spell Book"
        spellBookButton.bezelStyle = .rounded
        spellBookButton.target = self
        spellBookButton.action = #selector(viewSpellsAction)
        spellBookButton.autoresizingMask = [.minXMargin, .maxXMargin]
        buttonContainer.addSubview(spellBookButton)
        
        // Save button
        let saveButton = NSButton(frame: NSRect(x: buttonContainer.bounds.width - 100, y: 5, width: 100, height: 30))
        saveButton.title = "Save"
        saveButton.bezelStyle = .rounded
        saveButton.target = self
        saveButton.action = #selector(saveAction)
        saveButton.keyEquivalent = "\r" // Enter key
        saveButton.autoresizingMask = [.minXMargin]
        buttonContainer.addSubview(saveButton)
        
        contentView.addSubview(buttonContainer)
        
        self.contentView = contentView
    }
    
    func focusTextView() {
        // Set activation policy to regular so we can receive keyboard focus
        NSApp.setActivationPolicy(.regular)
        
        // Ensure app is active and window has focus before setting first responder
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
        self.orderFrontRegardless()
        
        // Delay to ensure window is fully ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self else { return }
            self.makeFirstResponder(self.textView)
        }
    }
    
    override func close() {
        super.close()
        // Return to accessory app mode when window closes
        NSApp.setActivationPolicy(.accessory)
    }
    
    @objc func saveAction() {
        let name = nameField.stringValue
        let command = textView.string
        
        // Create and save the spell
        let spell = Spell(name: name, command: command, gesturePoints: currentGesturePoints)
        SpellStorage.shared.addSpell(spell)
        
        onSave?(command)
        
        // Navigate to spell book after saving (don't just close)
        onViewSpells?()
        orderOut(nil)  // Hide this window without triggering close()
    }
    
    @objc func cancelAction() {
        onCancel?()
        close()
    }
    
    @objc func viewSpellsAction() {
        onViewSpells?()
        orderOut(nil)  // Hide this window without triggering close()
    }
    
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

