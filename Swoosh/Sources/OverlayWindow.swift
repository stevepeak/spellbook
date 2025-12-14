import Cocoa

class OverlayWindow: NSWindow {
    var sparkleView: SparkleView!
    var customCursor: NSCursor?
    
    init() {
        // Get the main screen size
        let screenRect = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1920, height: 1080)
        
        super.init(
            contentRect: screenRect,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        
        // Configure window for overlay
        self.level = .screenSaver
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = false
        self.ignoresMouseEvents = false
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.isReleasedWhenClosed = false
        
        // Create sparkle view
        sparkleView = SparkleView(frame: screenRect)
        self.contentView = sparkleView
        
        // Create custom wand cursor
        createWandCursor()
    }
    
    func createWandCursor() {
        let cursorSize = NSSize(width: 64, height: 64)
        let cursorImage = NSImage(size: cursorSize)
        
        cursorImage.lockFocus()
        
        // Draw the wand emoji
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 50)
        ]
        let wandString = "🪄"
        let stringSize = wandString.size(withAttributes: attributes)
        let drawPoint = NSPoint(
            x: (cursorSize.width - stringSize.width) / 2,
            y: (cursorSize.height - stringSize.height) / 2
        )
        wandString.draw(at: drawPoint, withAttributes: attributes)
        
        cursorImage.unlockFocus()
        
        // Hotspot at the tip of the wand (top-right area)
        customCursor = NSCursor(image: cursorImage, hotSpot: NSPoint(x: 50, y: 10))
    }
    
    func showOverlay() {
        self.orderFrontRegardless()
        self.makeKeyAndOrderFront(nil)
        customCursor?.push()
        sparkleView.isActive = true
    }
    
    func hideOverlay() {
        sparkleView.isActive = false
        NSCursor.pop()
        // Don't clear sparkles - let them fade naturally
        // The sparkle view will notify us when all sparkles are gone
        sparkleView.onAllSparklesFaded = { [weak self] in
            self?.orderOut(nil)
        }
    }
    
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

