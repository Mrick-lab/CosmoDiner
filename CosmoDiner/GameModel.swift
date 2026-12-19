import Foundation
import SwiftUI
import SpriteKit

// MARK: - Catalogue

struct Dish {
    let name: String
    let emoji: String
    let basePrice: Double
    let cookTime: Double
    let unlockCost: Double
}

enum Catalog {
    static let dishes: [Dish] = [
        Dish(name: "Frites lunaires", emoji: "🍟", basePrice: 4, cookTime: 3, unlockCost: 0),
        Dish(name: "Burger nébuleuse", emoji: "🍔", basePrice: 14, cookTime: 4, unlockCost: 120),
        Dish(name: "Soupe comète", emoji: "🍜", basePrice: 45, cookTime: 5, unlockCost: 900),
        Dish(name: "Pizza météore", emoji: "🍕", basePrice: 150, cookTime: 6, unlockCost: 6_000),
        Dish(name: "Sushis de Saturne", emoji: "🍣", basePrice: 500, cookTime: 7, unlockCost: 40_000),
        Dish(name: "Tacos supernova", emoji: "🌮", basePrice: 1_800, cookTime: 8, unlockCost: 250_000),
        Dish(name: "Gâteau galaxie", emoji: "🎂", basePrice: 6_500, cookTime: 9, unlockCost: 1_800_000),
        Dish(name: "Glace trou noir", emoji: "🍨", basePrice: 25_000, cookTime: 10, unlockCost: 15_000_000),
    ]

    static let aliens = ["👽", "👾", "🤖", "🐙", "🦑", "👻", "🐸", "🦖"]
}

// MARK: - Sauvegarde

struct SaveData: Codable {
    var money: Double = 0
    var totalEarned: Double = 0
    var customersServed: Int = 0
    var dishLevels: [Int] = [1, 0, 0, 0, 0, 0, 0, 0]
    var chefLevel: Int = 1
    var waiterLevel: Int = 1
    var tables: Int = 2
    var decorLevel: Int = 0
    var infiniteMoney: Bool = false
    var lastSave: Date = Date()
}

// MARK: - Modèle du jeu

final class GameModel: ObservableObject {
    @Published private(set) var data: SaveData
    @Published var offlineEarnings: Double = 0

    static let maxTables = 12
    static let eatTime: Double = 2.5
    private static let saveKey = "cosmodiner.save.v1"

    private var lastSaveDate: Date
    private var saveTimer: Timer?

    lazy var scene: GameScene = {
        let s = GameScene(size: CGSize(width: 390, height: 844))
        s.scaleMode = .resizeFill
        s.model = self
        return s
    }()

    init() {
        var loaded = SaveData()
        if let raw = UserDefaults.standard.data(forKey: Self.saveKey),
           let decoded = try? JSONDecoder().decode(SaveData.self, from: raw) {
            loaded = decoded
        }
        while loaded.dishLevels.count < Catalog.dishes.count { loaded.dishLevels.append(0) }
        if loaded.dishLevels[0] < 1 { loaded.dishLevels[0] = 1 }
        _data = Published(initialValue: loaded)
        lastSaveDate = loaded.lastSave
        applyOfflineEarnings()
        saveTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.save()
        }
    }

    // MARK: Lecture

    var money: Double { data.money }
    var isInfinite: Bool { data.infiniteMoney }

    func level(ofDish i: Int) -> Int { data.dishLevels[i] }
    func isUnlocked(_ i: Int) -> Bool { data.dishLevels[i] > 0 }
    var unlockedDishes: [Int] { Catalog.dishes.indices.filter { isUnlocked($0) } }
    var nextLockedDish: Int? { Catalog.dishes.indices.first { !isUnlocked($0) } }

    var decorMultiplier: Double { 1 + 0.25 * Double(data.decorLevel) }

    func price(ofDish i: Int) -> Double {
        let lvl = data.dishLevels[i]
        guard lvl > 0 else { return 0 }
        let milestones = pow(2.0, Double(lvl / 25))
        return Catalog.dishes[i].basePrice * Double(lvl) * milestones * decorMultiplier
    }

    func dishCost(_ i: Int) -> Double {
        let lvl = data.dishLevels[i]
        let dish = Catalog.dishes[i]
        if lvl == 0 { return dish.unlockCost }
        return dish.basePrice * 3 * pow(1.14, Double(lvl - 1))
    }

    var cookSpeed: Double { 1 + 0.2 * Double(data.chefLevel - 1) }
    var chefCost: Double { 30 * pow(1.55, Double(data.chefLevel - 1)) }

    var spawnInterval: Double { max(0.5, 3.0 / (1 + 0.18 * Double(data.waiterLevel - 1))) }
    var waiterCost: Double { 25 * pow(1.5, Double(data.waiterLevel - 1)) }

    var tableCost: Double { 50 * pow(2.4, Double(data.tables - 2)) }
    var decorCost: Double { 250 * pow(2.2, Double(data.decorLevel)) }

    var incomePerSecond: Double {
        let dishes = unlockedDishes
        guard !dishes.isEmpty else { return 0 }
        let count = Double(dishes.count)
        let avgPrice = dishes.map { price(ofDish: $0) }.reduce(0, +) / count
        let avgCook = dishes.map { Catalog.dishes[$0].cookTime }.reduce(0, +) / count
        let cycle = avgCook / cookSpeed + Self.eatTime + 2.5
        let rate = min(1 / spawnInterval, Double(data.tables) / cycle)
        return rate * avgPrice
    }

    // MARK: Achats

    func canAfford(_ cost: Double) -> Bool { data.infiniteMoney || data.money >= cost }

    private func spend(_ cost: Double) -> Bool {
        guard canAfford(cost) else { return false }
        if !data.infiniteMoney { data.money -= cost }
        return true
    }

    func earn(_ amount: Double) {
        data.money += amount
        data.totalEarned += amount
        data.customersServed += 1
    }

    func buyDish(_ i: Int) {
        if !isUnlocked(i) && i != nextLockedDish { return }
        guard spend(dishCost(i)) else { return }
        data.dishLevels[i] += 1
    }

    func buyChef() {
        guard spend(chefCost) else { return }
        data.chefLevel += 1
    }

    func buyWaiter() {
        guard spend(waiterCost) else { return }
        data.waiterLevel += 1
    }

    func buyTable() {
        guard data.tables < Self.maxTables, spend(tableCost) else { return }
        data.tables += 1
    }

    func buyDecor() {
        guard spend(decorCost) else { return }
        data.decorLevel += 1
    }

    func setInfiniteMoney(_ on: Bool) {
        data.infiniteMoney = on
        save()
    }

    func resetGame() {
        data = SaveData()
        save()
    }

    // MARK: Hors ligne & sauvegarde

    func applyOfflineEarnings() {
        let elapsed = Date().timeIntervalSince(lastSaveDate)
        guard elapsed > 60 else { return }
        let capped = min(elapsed, 2 * 3600)
        let gain = incomePerSecond * capped * 0.5
        lastSaveDate = Date()
        guard gain > 0 else { return }
        data.money += gain
        data.totalEarned += gain
        offlineEarnings = gain
    }

    func save() {
        lastSaveDate = Date()
        var copy = data
        copy.lastSave = lastSaveDate
        if let raw = try? JSONEncoder().encode(copy) {
            UserDefaults.standard.set(raw, forKey: Self.saveKey)
        }
    }
}
