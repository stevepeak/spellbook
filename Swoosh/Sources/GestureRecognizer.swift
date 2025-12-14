import Foundation
import Cocoa

struct GestureRecognizer {
    // Number of points to resample to for comparison (fewer = more forgiving)
    static let resampleCount = 32
    
    // Threshold for considering gestures a match (higher = more lenient)
    static let matchThreshold: CGFloat = 0.35
    
    /// Attempts to find a matching spell for the given gesture points
    /// Returns the matched spell if found, nil otherwise
    static func findMatchingSpell(for gesturePoints: [NSPoint]) -> Spell? {
        guard gesturePoints.count > 5 else { return nil }
        
        let normalizedInput = normalizeGesture(gesturePoints)
        let spells = SpellStorage.shared.getAllSpells()
        
        var bestMatch: Spell? = nil
        var bestScore: CGFloat = CGFloat.greatestFiniteMagnitude
        
        for spell in spells {
            let spellPoints = spell.nsPoints
            guard spellPoints.count > 5 else { continue }
            
            let normalizedSpell = normalizeGesture(spellPoints)
            let score = compareGestures(normalizedInput, normalizedSpell)
            
            if score < matchThreshold && score < bestScore {
                bestScore = score
                bestMatch = spell
            }
        }
        
        return bestMatch
    }
    
    /// Normalize a gesture: resample, center, and scale to unit square
    static func normalizeGesture(_ points: [NSPoint]) -> [NSPoint] {
        var resampled = resample(points, to: resampleCount)
        resampled = translateToOrigin(resampled)
        resampled = scaleToUnit(resampled)
        return resampled
    }
    
    /// Resample the gesture to a fixed number of evenly-spaced points (iterative)
    static func resample(_ points: [NSPoint], to count: Int) -> [NSPoint] {
        guard points.count > 1 else { return points }
        
        let totalLength = pathLength(points)
        guard totalLength > 0 else { return points }
        
        let intervalLength = totalLength / CGFloat(count - 1)
        
        var resampled: [NSPoint] = [points[0]]
        var accumulatedDistance: CGFloat = 0
        var prevPoint = points[0]
        var pointIndex = 1
        
        while resampled.count < count && pointIndex < points.count {
            let currPoint = points[pointIndex]
            let segmentLength = distance(prevPoint, currPoint)
            
            if segmentLength == 0 {
                pointIndex += 1
                continue
            }
            
            if accumulatedDistance + segmentLength >= intervalLength {
                // We need to place a point on this segment
                let remaining = intervalLength - accumulatedDistance
                let t = remaining / segmentLength
                let newPoint = NSPoint(
                    x: prevPoint.x + t * (currPoint.x - prevPoint.x),
                    y: prevPoint.y + t * (currPoint.y - prevPoint.y)
                )
                resampled.append(newPoint)
                prevPoint = newPoint
                accumulatedDistance = 0
                // Don't increment pointIndex - we might need more points on this segment
            } else {
                accumulatedDistance += segmentLength
                prevPoint = currPoint
                pointIndex += 1
            }
        }
        
        // Ensure we have exactly 'count' points
        while resampled.count < count {
            resampled.append(resampled.last ?? .zero)
        }
        
        return Array(resampled.prefix(count))
    }
    
    /// Translate gesture so its centroid is at the origin
    static func translateToOrigin(_ points: [NSPoint]) -> [NSPoint] {
        let centroid = centroid(of: points)
        return points.map { NSPoint(x: $0.x - centroid.x, y: $0.y - centroid.y) }
    }
    
    /// Scale gesture to fit in a unit square
    static func scaleToUnit(_ points: [NSPoint]) -> [NSPoint] {
        let bounds = boundingBox(points)
        let maxDimension = max(bounds.width, bounds.height)
        
        guard maxDimension > 0 else { return points }
        
        return points.map { NSPoint(x: $0.x / maxDimension, y: $0.y / maxDimension) }
    }
    
    /// Compare two normalized gestures and return a similarity score
    /// Lower score = more similar (0 = identical)
    static func compareGestures(_ a: [NSPoint], _ b: [NSPoint]) -> CGFloat {
        guard a.count == b.count else { return CGFloat.greatestFiniteMagnitude }
        
        var totalDistance: CGFloat = 0
        for i in 0..<a.count {
            totalDistance += distance(a[i], b[i])
        }
        
        return totalDistance / CGFloat(a.count)
    }
    
    // MARK: - Helper functions
    
    static func distance(_ a: NSPoint, _ b: NSPoint) -> CGFloat {
        return hypot(a.x - b.x, a.y - b.y)
    }
    
    static func pathLength(_ points: [NSPoint]) -> CGFloat {
        var length: CGFloat = 0
        for i in 1..<points.count {
            length += distance(points[i - 1], points[i])
        }
        return length
    }
    
    static func centroid(of points: [NSPoint]) -> NSPoint {
        guard !points.isEmpty else { return .zero }
        let sumX = points.reduce(0) { $0 + $1.x }
        let sumY = points.reduce(0) { $0 + $1.y }
        return NSPoint(x: sumX / CGFloat(points.count), y: sumY / CGFloat(points.count))
    }
    
    static func boundingBox(_ points: [NSPoint]) -> NSRect {
        guard !points.isEmpty else { return .zero }
        
        let minX = points.map { $0.x }.min() ?? 0
        let maxX = points.map { $0.x }.max() ?? 0
        let minY = points.map { $0.y }.min() ?? 0
        let maxY = points.map { $0.y }.max() ?? 0
        
        return NSRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}

