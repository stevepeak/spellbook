import Cocoa

struct Sparkle {
    var position: NSPoint
    var velocity: NSPoint
    var size: CGFloat
    var opacity: CGFloat
    var color: NSColor
    var rotation: CGFloat
    var rotationSpeed: CGFloat
    var lifetime: CGFloat
    var maxLifetime: CGFloat
    var type: SparkleType
    
    enum SparkleType {
        case star
        case circle
        case diamond
        case pixieDust
    }
}

class SparkleView: NSView {
    var sparkles: [Sparkle] = []
    var isActive = false
    var isMouseDown = false
    var lastMousePosition: NSPoint = .zero
    var displayLink: CVDisplayLink?
    var animationTimer: Timer?
    var onAllSparklesFaded: (() -> Void)?
    
    // Gesture recording
    var gesturePoints: [NSPoint] = []
    var onGestureComplete: (([NSPoint]) -> Void)?
    
    // Colors for magical effect
    let sparkleColors: [NSColor] = [
        NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1.0),   // Gold
        NSColor(red: 1.0, green: 0.6, blue: 0.8, alpha: 1.0),    // Pink
        NSColor(red: 0.6, green: 0.8, blue: 1.0, alpha: 1.0),    // Light Blue
        NSColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),    // White
        NSColor(red: 0.8, green: 0.6, blue: 1.0, alpha: 1.0),    // Lavender
        NSColor(red: 0.4, green: 1.0, blue: 0.8, alpha: 1.0),    // Mint
    ]
    
    override init(frame: NSRect) {
        super.init(frame: frame)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    func setupView() {
        self.wantsLayer = true
        self.layer?.backgroundColor = NSColor.clear.cgColor
        
        // Start animation timer
        animationTimer = Timer.scheduledTimer(withTimeInterval: 1.0/60.0, repeats: true) { [weak self] _ in
            self?.updateSparkles()
        }
    }
    
    override func mouseDown(with event: NSEvent) {
        guard isActive else { return }
        isMouseDown = true
        lastMousePosition = event.locationInWindow
        
        // Start recording gesture
        gesturePoints = [lastMousePosition]
        
        createSparklesAt(lastMousePosition)
    }
    
    override func mouseDragged(with event: NSEvent) {
        guard isActive && isMouseDown else { return }
        let currentPosition = event.locationInWindow
        
        // Record gesture point (sample every few pixels to avoid too many points)
        let distance = hypot(currentPosition.x - lastMousePosition.x, 
                            currentPosition.y - lastMousePosition.y)
        if distance > 3 {
            gesturePoints.append(currentPosition)
        }
        
        // Create sparkles along the path
        let steps = max(1, Int(distance / 5))
        
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let interpolatedX = lastMousePosition.x + (currentPosition.x - lastMousePosition.x) * t
            let interpolatedY = lastMousePosition.y + (currentPosition.y - lastMousePosition.y) * t
            createSparklesAt(NSPoint(x: interpolatedX, y: interpolatedY))
        }
        
        lastMousePosition = currentPosition
    }
    
    override func mouseUp(with event: NSEvent) {
        isMouseDown = false
        
        // Create a burst of sparkles on release (only if active)
        if isActive {
            for _ in 0..<20 {
                createSparklesAt(event.locationInWindow, burst: true)
            }
        }
        
        // ALWAYS check for gesture completion - even if ESC was released before mouse
        // This fixes the race condition where releasing ESC before mouse loses the gesture
        if gesturePoints.count > 5 {
            let capturedPoints = gesturePoints
            gesturePoints = []
            print("🔮 Gesture captured with \(capturedPoints.count) points, triggering completion...")
            onGestureComplete?(capturedPoints)
        } else if gesturePoints.count > 0 {
            print("🔮 Gesture too short (\(gesturePoints.count) points), discarding")
            gesturePoints = []
        }
    }
    
    func createSparklesAt(_ position: NSPoint, burst: Bool = false) {
        let numSparkles = burst ? 1 : Int.random(in: 3...6)
        
        for _ in 0..<numSparkles {
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let speed = burst ? CGFloat.random(in: 3...8) : CGFloat.random(in: 1...4)
            let velocity = NSPoint(
                x: cos(angle) * speed,
                y: sin(angle) * speed + CGFloat.random(in: 1...3) // slight upward bias
            )
            
            let sparkle = Sparkle(
                position: NSPoint(
                    x: position.x + CGFloat.random(in: -10...10),
                    y: position.y + CGFloat.random(in: -10...10)
                ),
                velocity: velocity,
                size: CGFloat.random(in: 4...12),
                opacity: 1.0,
                color: sparkleColors.randomElement()!,
                rotation: CGFloat.random(in: 0...(2 * .pi)),
                rotationSpeed: CGFloat.random(in: -0.2...0.2),
                lifetime: 0,
                maxLifetime: CGFloat.random(in: 30...60),
                type: Sparkle.SparkleType.allCases.randomElement()!
            )
            
            sparkles.append(sparkle)
        }
        
        // Create pixie dust trail
        for _ in 0..<2 {
            let dust = Sparkle(
                position: position,
                velocity: NSPoint(
                    x: CGFloat.random(in: -1...1),
                    y: CGFloat.random(in: -2...0)
                ),
                size: CGFloat.random(in: 2...4),
                opacity: 0.8,
                color: sparkleColors.randomElement()!.withAlphaComponent(0.6),
                rotation: 0,
                rotationSpeed: 0,
                lifetime: 0,
                maxLifetime: CGFloat.random(in: 20...40),
                type: .pixieDust
            )
            sparkles.append(dust)
        }
    }
    
    func updateSparkles() {
        var updatedSparkles: [Sparkle] = []
        
        for var sparkle in sparkles {
            sparkle.lifetime += 1
            
            if sparkle.lifetime < sparkle.maxLifetime {
                // Update position with gravity effect
                sparkle.position.x += sparkle.velocity.x
                sparkle.position.y += sparkle.velocity.y
                sparkle.velocity.y -= 0.05 // gravity
                
                // Update rotation
                sparkle.rotation += sparkle.rotationSpeed
                
                // Fade out
                let progress = sparkle.lifetime / sparkle.maxLifetime
                sparkle.opacity = 1.0 - pow(progress, 2)
                
                // Shrink slightly
                sparkle.size *= 0.99
                
                updatedSparkles.append(sparkle)
            }
        }
        
        sparkles = updatedSparkles
        
        DispatchQueue.main.async { [weak self] in
            self?.needsDisplay = true
            
            // If we're no longer active and all sparkles are gone, notify
            if let self = self, !self.isActive && self.sparkles.isEmpty {
                self.onAllSparklesFaded?()
                self.onAllSparklesFaded = nil
            }
        }
    }
    
    func clearSparkles() {
        sparkles.removeAll()
        needsDisplay = true
    }
    
    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        
        // Clear background
        context.clear(dirtyRect)
        
        // Draw each sparkle
        for sparkle in sparkles {
            context.saveGState()
            
            // Move to sparkle position and rotate
            context.translateBy(x: sparkle.position.x, y: sparkle.position.y)
            context.rotate(by: sparkle.rotation)
            
            // Set color with opacity
            let color = sparkle.color.withAlphaComponent(sparkle.opacity)
            context.setFillColor(color.cgColor)
            
            // Add glow effect
            context.setShadow(offset: .zero, blur: sparkle.size * 0.5, color: color.cgColor)
            
            switch sparkle.type {
            case .star:
                drawStar(context: context, size: sparkle.size)
            case .circle:
                drawCircle(context: context, size: sparkle.size)
            case .diamond:
                drawDiamond(context: context, size: sparkle.size)
            case .pixieDust:
                drawPixieDust(context: context, size: sparkle.size, opacity: sparkle.opacity)
            }
            
            context.restoreGState()
        }
    }
    
    func drawStar(context: CGContext, size: CGFloat) {
        let points = 4
        let outerRadius = size
        let innerRadius = size * 0.4
        
        let path = CGMutablePath()
        
        for i in 0..<(points * 2) {
            let radius = i % 2 == 0 ? outerRadius : innerRadius
            let angle = CGFloat(i) * .pi / CGFloat(points) - .pi / 2
            let x = cos(angle) * radius
            let y = sin(angle) * radius
            
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        path.closeSubpath()
        
        context.addPath(path)
        context.fillPath()
    }
    
    func drawCircle(context: CGContext, size: CGFloat) {
        let rect = CGRect(x: -size/2, y: -size/2, width: size, height: size)
        context.fillEllipse(in: rect)
    }
    
    func drawDiamond(context: CGContext, size: CGFloat) {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: size))
        path.addLine(to: CGPoint(x: size * 0.5, y: 0))
        path.addLine(to: CGPoint(x: 0, y: -size))
        path.addLine(to: CGPoint(x: -size * 0.5, y: 0))
        path.closeSubpath()
        
        context.addPath(path)
        context.fillPath()
    }
    
    func drawPixieDust(context: CGContext, size: CGFloat, opacity: CGFloat) {
        // Small glowing dot
        let rect = CGRect(x: -size/2, y: -size/2, width: size, height: size)
        
        // Extra glow for pixie dust
        context.setShadow(offset: .zero, blur: size * 2, color: NSColor.white.withAlphaComponent(opacity * 0.5).cgColor)
        context.fillEllipse(in: rect)
    }
    
    override var acceptsFirstResponder: Bool { true }
    
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    
    deinit {
        animationTimer?.invalidate()
    }
}

extension Sparkle.SparkleType: CaseIterable {}

