import Foundation
import SwiftUI

enum GameMode: String, CaseIterable, Identifiable, Codable {
    case campaign
    case endless
    case bossRush
    case blitz

    var id: String { rawValue }

    var title: String {
        switch self {
        case .campaign: return "ストーリー"
        case .endless: return "エンドレス"
        case .bossRush: return "ボスラッシュ"
        case .blitz: return "ブリッツ3分"
        }
    }

    var subtitle: String {
        switch self {
        case .campaign: return "ウェーブを突破しボスを討伐"
        case .endless: return "限界突破の耐久ハイスコア戦"
        case .bossRush: return "強化状態で連続ボス連戦"
        case .blitz: return "EXP3倍・超高速インフレ戦"
        }
    }

    var icon: String {
        switch self {
        case .campaign: return "flag.fill"
        case .endless: return "infinity"
        case .bossRush: return "flame.fill"
        case .blitz: return "bolt.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .campaign: return Color(red: 0.25, green: 0.85, blue: 1.0)
        case .endless: return Color(red: 0.72, green: 0.42, blue: 1.0)
        case .bossRush: return Color(red: 1.0, green: 0.35, blue: 0.35)
        case .blitz: return Color(red: 1.0, green: 0.82, blue: 0.2)
        }
    }
}

enum StageID: Int, CaseIterable, Identifiable, Codable {
    case neonDistrict = 0
    case reactorCore = 1
    case voidCitadel = 2

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .neonDistrict: return "ネオン街区"
        case .reactorCore: return "リアクター中枢"
        case .voidCitadel: return "虚空の城塞"
        }
    }

    var subtitle: String {
        switch self {
        case .neonDistrict: return "標準難易度 • サイバー市街地"
        case .reactorCore: return "中級難易度 • 高熱エネルギー炉"
        case .voidCitadel: return "上級難易度 • 異次元要塞"
        }
    }

    var enemyHPMultiplier: Double {
        switch self {
        case .neonDistrict: return 1.0
        case .reactorCore: return 1.45
        case .voidCitadel: return 2.0
        }
    }

    var enemyDamageMultiplier: Double {
        switch self {
        case .neonDistrict: return 1.0
        case .reactorCore: return 1.25
        case .voidCitadel: return 1.55
        }
    }

    var rewardMultiplier: Double {
        switch self {
        case .neonDistrict: return 1.0
        case .reactorCore: return 1.4
        case .voidCitadel: return 1.9
        }
    }

    var bgTopHex: UInt32 {
        switch self {
        case .neonDistrict: return 0x091326
        case .reactorCore: return 0x1F0D18
        case .voidCitadel: return 0x100A24
        }
    }

    var gridHex: UInt32 {
        switch self {
        case .neonDistrict: return 0x183459
        case .reactorCore: return 0x4A1D2B
        case .voidCitadel: return 0x2F1F5C
        }
    }
}

enum HeroID: String, CaseIterable, Identifiable, Codable {
    case vega
    case kuro
    case lyra

    var id: String { rawValue }

    var name: String {
        switch self {
        case .vega: return "ヴェガ"
        case .kuro: return "クロ"
        case .lyra: return "ライラ"
        }
    }

    var title: String {
        switch self {
        case .vega: return "サイバーランナー"
        case .kuro: return "シャドウブレード"
        case .lyra: return "アークメイジ"
        }
    }

    var startingWeapon: WeaponID {
        switch self {
        case .vega: return .kunai
        case .kuro: return .guardian
        case .lyra: return .lightning
        }
    }

    var overdriveName: String {
        switch self {
        case .vega: return "ノヴァバースト"
        case .kuro: return "クロノスラッシュ"
        case .lyra: return "オービタルストーム"
        }
    }

    var passiveBonusText: String {
        switch self {
        case .vega: return "EXP獲得 +15% • バランス型"
        case .kuro: return "攻撃力 +15% • 移動速度 +8%"
        case .lyra: return "クールダウン -12% • 範囲 +15%"
        }
    }

    var unlockCostGems: Int {
        switch self {
        case .vega: return 0
        case .kuro: return 300
        case .lyra: return 600
        }
    }

    var baseHP: Double {
        switch self {
        case .vega: return 120
        case .kuro: return 105
        case .lyra: return 100
        }
    }

    var baseDamageBonus: Double {
        switch self {
        case .vega: return 1.0
        case .kuro: return 1.15
        case .lyra: return 1.08
        }
    }

    var baseSpeedBonus: Double {
        switch self {
        case .vega: return 1.0
        case .kuro: return 1.08
        case .lyra: return 1.02
        }
    }

    var baseCooldownScale: Double {
        switch self {
        case .vega: return 1.0
        case .kuro: return 0.96
        case .lyra: return 0.88
        }
    }

    var colorHex: UInt32 {
        switch self {
        case .vega: return 0x38E8FF
        case .kuro: return 0xFF4F79
        case .lyra: return 0xB56BFF
        }
    }

    var accentColor: Color {
        switch self {
        case .vega: return Color(red: 0.22, green: 0.91, blue: 1.0)
        case .kuro: return Color(red: 1.0, green: 0.31, blue: 0.47)
        case .lyra: return Color(red: 0.71, green: 0.42, blue: 1.0)
        }
    }
}

enum WeaponID: String, CaseIterable, Identifiable, Codable {
    case kunai
    case guardian
    case forcefield
    case lightning
    case drill
    case molotov

    var id: String { rawValue }

    var name: String {
        switch self {
        case .kunai: return "クナイ"
        case .guardian: return "ガーディアン"
        case .forcefield: return "フォースフィールド"
        case .lightning: return "ライトニング"
        case .drill: return "ドリルショット"
        case .molotov: return "モロトフ"
        }
    }

    var evoName: String {
        switch self {
        case .kunai: return "スピリット手裏剣"
        case .guardian: return "ディフェンダー"
        case .forcefield: return "圧力フィールド"
        case .lightning: return "スーパーセル"
        case .drill: return "ウィスラーアロー"
        case .molotov: return "フューエルバレル"
        }
    }

    var icon: String {
        switch self {
        case .kunai: return "paperplane.fill"
        case .guardian: return "circle.dashed"
        case .forcefield: return "dot.radiowaves.left.and.right"
        case .lightning: return "bolt.fill"
        case .drill: return "arrowtriangle.forward.fill"
        case .molotov: return "flame.fill"
        }
    }

    var requiredPassiveForEvo: PassiveID {
        switch self {
        case .kunai: return .scroll
        case .guardian: return .heFuel
        case .forcefield: return .energyDrink
        case .lightning: return .energyCube
        case .drill: return .hiPowerBullet
        case .molotov: return .roninArmor
        }
    }

    var shortDescription: String {
        switch self {
        case .kunai: return "最寄りの敵へ自動追尾する連射刃"
        case .guardian: return "周囲を高速周回する回転ブレード"
        case .forcefield: return "周囲に持続ダメージと減速オーラ"
        case .lightning: return "ランダムな敵に高威力の落雷"
        case .drill: return "画面端で跳弾し貫通するドリル"
        case .molotov: return "火炎ゾーンを展開して継続燃焼"
        }
    }

    var evoDescription: String {
        switch self {
        case .kunai: return "無休の超高速貫通手裏剣ストーム"
        case .guardian: return "常時展開の巨大プラズマシールド"
        case .forcefield: return "広範囲に圧力ダメージ＋HP微回復"
        case .lightning: return "連鎖する超電導サンダーストーム"
        case .drill: return "超高速で敵を追尾し続ける矢"
        case .molotov: return "蒼炎の巨大バレルで広域焼却"
        }
    }

    var accentColor: Color {
        switch self {
        case .kunai: return Color(red: 0.35, green: 0.9, blue: 1.0)
        case .guardian: return Color(red: 0.45, green: 1.0, blue: 0.72)
        case .forcefield: return Color(red: 0.65, green: 0.52, blue: 1.0)
        case .lightning: return Color(red: 1.0, green: 0.88, blue: 0.25)
        case .drill: return Color(red: 1.0, green: 0.56, blue: 0.22)
        case .molotov: return Color(red: 1.0, green: 0.32, blue: 0.38)
        }
    }
}

enum PassiveID: String, CaseIterable, Identifiable, Codable {
    case hiPowerBullet
    case energyCube
    case energyDrink
    case shoes
    case heFuel
    case magnet
    case roninArmor
    case scroll

    var id: String { rawValue }

    var name: String {
        switch self {
        case .hiPowerBullet: return "ハイパワー弾"
        case .energyCube: return "エネルギーキューブ"
        case .energyDrink: return "フィットネスガイド"
        case .shoes: return "スポーツシューズ"
        case .heFuel: return "HE燃料"
        case .magnet: return "マグネット"
        case .roninArmor: return "ロニン鎧"
        case .scroll: return "強欲の巻物"
        }
    }

    var icon: String {
        switch self {
        case .hiPowerBullet: return "scope"
        case .energyCube: return "cube.fill"
        case .energyDrink: return "heart.fill"
        case .shoes: return "figure.run"
        case .heFuel: return "burst.fill"
        case .magnet: return "magnet"
        case .roninArmor: return "shield.fill"
        case .scroll: return "sparkles"
        }
    }

    var shortDescription: String {
        switch self {
        case .hiPowerBullet: return "攻撃力 +10%"
        case .energyCube: return "クールダウン -8%"
        case .energyDrink: return "最大HP +18% & 回復"
        case .shoes: return "移動速度 +8%"
        case .heFuel: return "攻撃範囲・弾サイズ +10%"
        case .magnet: return "アイテム回収範囲 +28%"
        case .roninArmor: return "被ダメージ -8%"
        case .scroll: return "獲得EXP +12%"
        }
    }

    var accentColor: Color {
        switch self {
        case .hiPowerBullet: return .orange
        case .energyCube: return .cyan
        case .energyDrink: return .green
        case .shoes: return .mint
        case .heFuel: return .red
        case .magnet: return .purple
        case .roninArmor: return .blue
        case .scroll: return .yellow
        }
    }
}

enum SkillChoice: Identifiable {
    case weapon(WeaponID, nextLevel: Int)
    case passive(PassiveID, nextLevel: Int)
    case evolve(WeaponID)
    case supplyHeal
    case supplyGold

    var id: String {
        switch self {
        case .weapon(let w, let lvl): return "w_\(w.rawValue)_\(lvl)"
        case .passive(let p, let lvl): return "p_\(p.rawValue)_\(lvl)"
        case .evolve(let w): return "evo_\(w.rawValue)"
        case .supplyHeal: return "heal"
        case .supplyGold: return "gold"
        }
    }

    var title: String {
        switch self {
        case .weapon(let w, _): return w.name
        case .passive(let p, _): return p.name
        case .evolve(let w): return "EVO: \(w.evoName)"
        case .supplyHeal: return "ナノリペア"
        case .supplyGold: return "ゴールドパック"
        }
    }

    var badge: String {
        switch self {
        case .weapon(_, let lvl): return lvl == 1 ? "NEW" : "Lv.\(lvl)"
        case .passive(_, let lvl): return lvl == 1 ? "NEW" : "Lv.\(lvl)"
        case .evolve: return "進化!"
        case .supplyHeal: return "回復"
        case .supplyGold: return "報酬"
        }
    }

    var description: String {
        switch self {
        case .weapon(let w, _): return w.shortDescription
        case .passive(let p, _): return p.shortDescription
        case .evolve(let w): return w.evoDescription
        case .supplyHeal: return "HPを40%回復"
        case .supplyGold: return "コイン +120 獲得"
        }
    }

    var icon: String {
        switch self {
        case .weapon(let w, _): return w.icon
        case .passive(let p, _): return p.icon
        case .evolve(let w): return w.icon
        case .supplyHeal: return "cross.fill"
        case .supplyGold: return "dollarsign.circle.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .weapon(let w, _): return w.accentColor
        case .passive(let p, _): return p.accentColor
        case .evolve: return Color(red: 1.0, green: 0.84, blue: 0.18)
        case .supplyHeal: return .green
        case .supplyGold: return .yellow
        }
    }

    var isEvo: Bool {
        if case .evolve = self { return true }
        return false
    }
}

enum EnemyKind: String, CaseIterable {
    case drone
    case swarm
    case tank
    case shooter
    case elite
    case boss

    var baseHP: Double {
        switch self {
        case .drone: return 22
        case .swarm: return 14
        case .tank: return 78
        case .shooter: return 36
        case .elite: return 320
        case .boss: return 1450
        }
    }

    var baseSpeed: CGFloat {
        switch self {
        case .drone: return 78
        case .swarm: return 108
        case .tank: return 50
        case .shooter: return 62
        case .elite: return 74
        case .boss: return 68
        }
    }

    var baseDamage: Double {
        switch self {
        case .drone: return 10
        case .swarm: return 8
        case .tank: return 18
        case .shooter: return 12
        case .elite: return 24
        case .boss: return 30
        }
    }

    var expValue: Int {
        switch self {
        case .drone: return 10
        case .swarm: return 6
        case .tank: return 24
        case .shooter: return 16
        case .elite: return 95
        case .boss: return 260
        }
    }

    var coinValue: Int {
        switch self {
        case .drone: return 2
        case .swarm: return 1
        case .tank: return 6
        case .shooter: return 4
        case .elite: return 35
        case .boss: return 140
        }
    }

    var radius: CGFloat {
        switch self {
        case .drone: return 12
        case .swarm: return 9
        case .tank: return 17
        case .shooter: return 13
        case .elite: return 24
        case .boss: return 38
        }
    }
}

enum EquipmentSlot: String, CaseIterable, Identifiable, Codable {
    case weapon
    case armor
    case core

    var id: String { rawValue }

    var name: String {
        switch self {
        case .weapon: return "武装"
        case .armor: return "装甲"
        case .core: return "コア"
        }
    }

    var icon: String {
        switch self {
        case .weapon: return "bolt.horizontal.fill"
        case .armor: return "shield.lefthalf.filled"
        case .core: return "cpu.fill"
        }
    }
}

enum Rarity: Int, Codable, Comparable {
    case common = 0
    case rare = 1
    case epic = 2
    case legendary = 3

    static func < (lhs: Rarity, rhs: Rarity) -> Bool { lhs.rawValue < rhs.rawValue }

    var title: String {
        switch self {
        case .common: return "コモン"
        case .rare: return "レア"
        case .epic: return "エピック"
        case .legendary: return "レジェンド"
        }
    }

    var color: Color {
        switch self {
        case .common: return .gray
        case .rare: return Color(red: 0.25, green: 0.72, blue: 1.0)
        case .epic: return Color(red: 0.78, green: 0.36, blue: 1.0)
        case .legendary: return Color(red: 1.0, green: 0.78, blue: 0.16)
        }
    }
}

struct EquipmentItem: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var slot: EquipmentSlot
    var rarity: Rarity
    var level: Int
    var bonusATK: Int
    var bonusHP: Int

    var upgradeCostCoins: Int {
        80 + level * 65
    }

    var effectiveATK: Int {
        bonusATK + (level - 1) * (2 + rarity.rawValue)
    }

    var effectiveHP: Int {
        bonusHP + (level - 1) * (18 + rarity.rawValue * 8)
    }
}

enum AchievementID: String, CaseIterable, Identifiable, Codable {
    case firstKill
    case kill500
    case combo50
    case firstEvo
    case beatBoss
    case blitzMaster

    var id: String { rawValue }

    var title: String {
        switch self {
        case .firstKill: return "初陣"
        case .kill500: return "掃討者"
        case .combo50: return "連撃の鬼"
        case .firstEvo: return "兵器進化"
        case .beatBoss: return "ボスハンター"
        case .blitzMaster: return "ブリッツ制覇"
        }
    }

    var description: String {
        switch self {
        case .firstKill: return "敵を1体撃破する"
        case .kill500: return "累計500体撃破する"
        case .combo50: return "最大コンボ50を達成"
        case .firstEvo: return "武器をEVO進化させる"
        case .beatBoss: return "ボスを1体討伐する"
        case .blitzMaster: return "ブリッツ3分モードをクリア"
        }
    }

    var rewardGems: Int {
        switch self {
        case .firstKill: return 30
        case .kill500: return 120
        case .combo50: return 80
        case .firstEvo: return 100
        case .beatBoss: return 150
        case .blitzMaster: return 200
        }
    }
}

struct RunSummary: Identifiable {
    let id = UUID()
    let mode: GameMode
    let stage: StageID
    let victory: Bool
    let elapsedTime: TimeInterval
    let kills: Int
    let bossesDefeated: Int
    let levelReached: Int
    let maxCombo: Int
    let evolutionsAchieved: Int
    let coinsEarned: Int
    let gemsEarned: Int
    let isNewRecord: Bool
}
