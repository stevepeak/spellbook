import Foundation
import Cocoa

struct Spell: Codable, Identifiable {
    let id: UUID
    var name: String
    var command: String
    var gesturePoints: [SerializablePoint]
    let createdAt: Date
    var updatedAt: Date
    
    struct SerializablePoint: Codable {
        let x: CGFloat
        let y: CGFloat
        
        init(_ point: NSPoint) {
            self.x = point.x
            self.y = point.y
        }
        
        var nsPoint: NSPoint {
            return NSPoint(x: x, y: y)
        }
    }
    
    init(name: String, command: String, gesturePoints: [NSPoint]) {
        self.id = UUID()
        self.name = name
        self.command = command
        self.gesturePoints = gesturePoints.map { SerializablePoint($0) }
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    var nsPoints: [NSPoint] {
        return gesturePoints.map { $0.nsPoint }
    }
}

class SpellStorage {
    static let shared = SpellStorage()
    
    private let storageKey = "com.swoosh.spells"
    private var spells: [Spell] = []
    
    // Notification for when spells change
    static let spellsDidChangeNotification = Notification.Name("SpellsDidChange")
    
    private init() {
        loadSpells()
    }
    
    private func loadSpells() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else {
            spells = []
            return
        }
        
        do {
            spells = try JSONDecoder().decode([Spell].self, from: data)
        } catch {
            print("Failed to load spells: \(error)")
            spells = []
        }
    }
    
    private func saveSpells() {
        do {
            let data = try JSONEncoder().encode(spells)
            UserDefaults.standard.set(data, forKey: storageKey)
            NotificationCenter.default.post(name: SpellStorage.spellsDidChangeNotification, object: nil)
        } catch {
            print("Failed to save spells: \(error)")
        }
    }
    
    func getAllSpells() -> [Spell] {
        return spells.sorted { $0.updatedAt > $1.updatedAt }
    }
    
    func addSpell(_ spell: Spell) {
        spells.append(spell)
        saveSpells()
    }
    
    func updateSpell(_ spell: Spell) {
        if let index = spells.firstIndex(where: { $0.id == spell.id }) {
            var updatedSpell = spell
            updatedSpell.updatedAt = Date()
            spells[index] = updatedSpell
            saveSpells()
        }
    }
    
    func deleteSpell(id: UUID) {
        spells.removeAll { $0.id == id }
        saveSpells()
    }
    
    func getSpell(id: UUID) -> Spell? {
        return spells.first { $0.id == id }
    }
}

