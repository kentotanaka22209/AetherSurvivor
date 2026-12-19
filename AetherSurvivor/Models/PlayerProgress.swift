import Foundation
import SwiftUI

enum TalentID: String, CaseIterable, Identifiable, Codable {
    case attack
    case vitality
    case haste
    case greed
    case armor
    case overdrive

    var id: String { rawValue }

    var name: String {
        switch self {
        case .attack: return "攻撃強化"
        case .vitality: return "生命強化"
        case .haste: return "加速回路"
        case .greed: return "強欲プロトコル"
        case .armor: return "量子装甲"
        case .overdrive: return "OD増幅器"
        }
    }

    var description: String {
        switch self {
        case .attack: return "初期攻撃力 +5% / Lv"
        case .vitality: return "最大HP +18 / Lv"
        case .haste: return "移動速度 +2.5% / Lv"
        case .greed: return "獲得コイン +10% / Lv"
        case .armor: return "被ダメージ -2 / Lv"
        case .overdrive: return "OD蓄積速度 +8% / Lv"
        }
    }

    var icon: String {
        switch self {
        case .attack: return "flame.fill"
        case .vitality: return "heart.fill"
        case .haste: return "wind"
        case .greed: return "dollarsign.circle.fill"
        case .armor: return "shield.fill"
        case .overdrive: return "bolt.circle.fill"
        }
    }

    var maxLevel: Int { 10 }

    var accentColor: Color {
        switch self {
        case .attack: return .orange
        case .vitality: return .green
        case .haste: return .cyan
        case .greed: return .yellow
        case .armor: return .blue
        case .overdrive: return .purple
        }
    }
}

struct PlayerSaveData: Codable {
    var coins: Int = 500
    var gems: Int = 200
    var selectedHero: HeroID = .vega
    var unlockedHeroes: [HeroID] = [.vega]
    var selectedStage: StageID = .neonDistrict
    var talentLevels: [String: Int] = [:]
    var equipmentInventory: [EquipmentItem] = []
    var equippedIDs: [String: String] = [:]
    var totalKills: Int = 0
    var totalBossesDefeated: Int = 0
    var bestCombo: Int = 0
    var bestEndlessSeconds: Double = 0
    var bestBlitzKills: Int = 0
    var totalEvolutions: Int = 0
    var clearedStages: [Int] = []
    var claimedAchievements: [String] = []
    var completedAchievements: [String] = []
    var soundEnabled: Bool = true
    var hapticsEnabled: Bool = true
    var damageNumbersEnabled: Bool = true
    var version: Int = 1
}

@MainActor
final class PlayerProgressStore: ObservableObject {
    @Published var data: PlayerSaveData

    private let storageKey = "aether_survivor_save_v1"

    init() {
        if let raw = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(PlayerSaveData.self, from: raw) {
            self.data = decoded
        } else {
            self.data = Self.defaultData()
        }
        ensureStarterEquipment()
    }

    private static func defaultData() -> PlayerSaveData {
        var save = PlayerSaveData()
        let starterWeapon = EquipmentItem(
            id: "starter_wpn",
            name: "パルスブレード",
            slot: .weapon,
            rarity: .common,
            level: 1,
            bonusATK: 6,
            bonusHP: 0
        )
        let starterArmor = EquipmentItem(
            id: "starter_arm",
            name: "ナノベスト",
            slot: .armor,
            rarity: .common,
            level: 1,
            bonusATK: 0,
            bonusHP: 35
        )
        let starterCore = EquipmentItem(
            id: "starter_core",
            name: "エーテルセル",
            slot: .core,
            rarity: .rare,
            level: 1,
            bonusATK: 4,
            bonusHP: 20
        )
        save.equipmentInventory = [starterWeapon, starterArmor, starterCore]
        save.equippedIDs = [
            EquipmentSlot.weapon.rawValue: starterWeapon.id,
            EquipmentSlot.armor.rawValue: starterArmor.id,
            EquipmentSlot.core.rawValue: starterCore.id
        ]
        return save
    }

    private func ensureStarterEquipment() {
        if data.equipmentInventory.isEmpty {
            let defaults = Self.defaultData()
            data.equipmentInventory = defaults.equipmentInventory
            data.equippedIDs = defaults.equippedIDs
            save()
        }
    }

    func save() {
        if let encoded = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }

    func talentLevel(_ id: TalentID) -> Int {
        data.talentLevels[id.rawValue] ?? 0
    }

    func talentCost(_ id: TalentID) -> Int {
        let lvl = talentLevel(id)
        return 100 + lvl * 90
    }

    func upgradeTalent(_ id: TalentID) -> Bool {
        let lvl = talentLevel(id)
        guard lvl < id.maxLevel else { return false }
        let cost = talentCost(id)
        guard data.coins >= cost else { return false }
        data.coins -= cost
        data.talentLevels[id.rawValue] = lvl + 1
        save()
        return true
    }

    func equippedItem(for slot: EquipmentSlot) -> EquipmentItem? {
        guard let id = data.equippedIDs[slot.rawValue] else { return nil }
        return data.equipmentInventory.first(where: { $0.id == id })
    }

    func equip(_ item: EquipmentItem) {
        data.equippedIDs[item.slot.rawValue] = item.id
        save()
    }

    func upgradeEquipment(_ item: EquipmentItem) -> Bool {
        guard let index = data.equipmentInventory.firstIndex(where: { $0.id == item.id }) else { return false }
        let cost = data.equipmentInventory[index].upgradeCostCoins
        guard data.coins >= cost else { return false }
        data.coins -= cost
        data.equipmentInventory[index].level += 1
        save()
        return true
    }

    func pullSupplyBox() -> EquipmentItem? {
        let cost = 150
        guard data.gems >= cost else { return nil }
        data.gems -= cost

        let roll = Int.random(in: 0..<100)
        let rarity: Rarity
        if roll < 50 { rarity = .common }
        else if roll < 80 { rarity = .rare }
        else if roll < 95 { rarity = .epic }
        else { rarity = .legendary }

        let slot = EquipmentSlot.allCases.randomElement() ?? .weapon
        let baseName: String
        let atk: Int
        let hp: Int
        switch slot {
        case .weapon:
            baseName = ["フォトンブレード", "ハイパーライフル", "クロノダガー", "アークランサー"].randomElement()!
            atk = 8 + rarity.rawValue * 9
            hp = rarity.rawValue * 8
        case .armor:
            baseName = ["イージススーツ", "カーボンクローク", "ネオメイル", "ゼロアーマー"].randomElement()!
            atk = rarity.rawValue * 2
            hp = 45 + rarity.rawValue * 40
        case .core:
            baseName = ["シンギュラリティ", "パルスリアクター", "ボルテックスコア", "クォンタム核"].randomElement()!
            atk = 5 + rarity.rawValue * 5
            hp = 25 + rarity.rawValue * 24
        }

        let item = EquipmentItem(
            id: UUID().uuidString,
            name: baseName,
            slot: slot,
            rarity: rarity,
            level: 1,
            bonusATK: atk,
            bonusHP: hp
        )
        data.equipmentInventory.insert(item, at: 0)
        save()
        return item
    }

    func unlockHero(_ hero: HeroID) -> Bool {
        guard !data.unlockedHeroes.contains(hero) else {
            data.selectedHero = hero
            save()
            return true
        }
        guard data.gems >= hero.unlockCostGems else { return false }
        data.gems -= hero.unlockCostGems
        data.unlockedHeroes.append(hero)
        data.selectedHero = hero
        save()
        return true
    }

    func selectHero(_ hero: HeroID) {
        guard data.unlockedHeroes.contains(hero) else { return }
        data.selectedHero = hero
        save()
    }

    func totalEquipmentATK() -> Int {
        EquipmentSlot.allCases.compactMap { equippedItem(for: $0)?.effectiveATK }.reduce(0, +)
    }

    func totalEquipmentHP() -> Int {
        EquipmentSlot.allCases.compactMap { equippedItem(for: $0)?.effectiveHP }.reduce(0, +)
    }

    var computedDamageMultiplier: Double {
        let hero = data.selectedHero.baseDamageBonus
        let talent = 1.0 + Double(talentLevel(.attack)) * 0.05
        let equip = 1.0 + Double(totalEquipmentATK()) * 0.015
        return hero * talent * equip
    }

    var computedMaxHP: Double {
        data.selectedHero.baseHP + Double(talentLevel(.vitality)) * 18.0 + Double(totalEquipmentHP())
    }

    var computedSpeedMultiplier: Double {
        data.selectedHero.baseSpeedBonus * (1.0 + Double(talentLevel(.haste)) * 0.025)
    }

    var computedArmorReduction: Double {
        Double(talentLevel(.armor)) * 2.0
    }

    var computedCoinMultiplier: Double {
        1.0 + Double(talentLevel(.greed)) * 0.10
    }

    var computedOverdriveGainMultiplier: Double {
        1.0 + Double(talentLevel(.overdrive)) * 0.08
    }

    func recordRun(_ summary: RunSummary) -> RunSummary {
        var newRecord = false
        data.coins += summary.coinsEarned
        data.gems += summary.gemsEarned
        data.totalKills += summary.kills
        data.totalBossesDefeated += summary.bossesDefeated
        data.totalEvolutions += summary.evolutionsAchieved

        if summary.maxCombo > data.bestCombo {
            data.bestCombo = summary.maxCombo
            newRecord = true
        }
        if summary.mode == .endless && summary.elapsedTime > data.bestEndlessSeconds {
            data.bestEndlessSeconds = summary.elapsedTime
            newRecord = true
        }
        if summary.mode == .blitz && summary.kills > data.bestBlitzKills {
            data.bestBlitzKills = summary.kills
            newRecord = true
        }
        if summary.mode == .campaign && summary.victory && !data.clearedStages.contains(summary.stage.rawValue) {
            data.clearedStages.append(summary.stage.rawValue)
            newRecord = true
        }

        // Update achievements
        if data.totalKills >= 1 { markAchievement(.firstKill) }
        if data.totalKills >= 500 { markAchievement(.kill500) }
        if data.bestCombo >= 50 { markAchievement(.combo50) }
        if data.totalEvolutions >= 1 { markAchievement(.firstEvo) }
        if data.totalBossesDefeated >= 1 { markAchievement(.beatBoss) }
        if summary.mode == .blitz && summary.victory { markAchievement(.blitzMaster) }

        save()

        return RunSummary(
            mode: summary.mode,
            stage: summary.stage,
            victory: summary.victory,
            elapsedTime: summary.elapsedTime,
            kills: summary.kills,
            bossesDefeated: summary.bossesDefeated,
            levelReached: summary.levelReached,
            maxCombo: summary.maxCombo,
            evolutionsAchieved: summary.evolutionsAchieved,
            coinsEarned: summary.coinsEarned,
            gemsEarned: summary.gemsEarned,
            isNewRecord: newRecord
        )
    }

    private func markAchievement(_ id: AchievementID) {
        if !data.completedAchievements.contains(id.rawValue) {
            data.completedAchievements.append(id.rawValue)
        }
    }

    func claimAchievement(_ id: AchievementID) -> Bool {
        guard data.completedAchievements.contains(id.rawValue),
              !data.claimedAchievements.contains(id.rawValue) else {
            return false
        }
        data.claimedAchievements.append(id.rawValue)
        data.gems += id.rewardGems
        save()
        return true
    }

    func claimableAchievementCount() -> Int {
        AchievementID.allCases.filter {
            data.completedAchievements.contains($0.rawValue) &&
            !data.claimedAchievements.contains($0.rawValue)
        }.count
    }

    func dailyBonus() {
        data.coins += 250
        data.gems += 50
        save()
    }
}
