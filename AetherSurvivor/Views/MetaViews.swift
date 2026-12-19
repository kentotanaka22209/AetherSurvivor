import SwiftUI

struct HeroesView: View {
    @EnvironmentObject var progress: PlayerProgressStore

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("ヒーロー編成")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(HeroID.allCases) { hero in
                    let unlocked = progress.data.unlockedHeroes.contains(hero)
                    let selected = progress.data.selectedHero == hero
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(hero.accentColor.opacity(0.2))
                                    .frame(width: 60, height: 60)
                                Image(systemName: hero.startingWeapon.icon)
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(hero.accentColor)
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(hero.name) • \(hero.title)")
                                    .font(.system(size: 16, weight: .black))
                                    .foregroundColor(.white)
                                Text("初期武器: \(hero.startingWeapon.name)")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(hero.accentColor)
                                Text("必殺OD: \(hero.overdriveName)")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.yellow)
                            }
                            Spacer()
                        }

                        Text(hero.passiveBonusText)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.8))

                        Button(action: {
                            if unlocked {
                                progress.selectHero(hero)
                            } else {
                                _ = progress.unlockHero(hero)
                            }
                        }) {
                            Text(selected ? "出撃中" : (unlocked ? "このヒーローを選択" : "ダイヤ \(hero.unlockCostGems) で解放"))
                                .font(.system(size: 14, weight: .black))
                                .foregroundColor(selected ? .black : .white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .background(
                                    Capsule().fill(
                                        selected ? Color.cyan : (unlocked ? Color.white.opacity(0.18) : Color.purple)
                                    )
                                )
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color.white.opacity(0.06))
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(selected ? hero.accentColor : Color.white.opacity(0.1), lineWidth: selected ? 2 : 1))
                    )
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.04, green: 0.07, blue: 0.16).ignoresSafeArea())
    }
}

struct GearView: View {
    @EnvironmentObject var progress: PlayerProgressStore
    @State private var lastPulled: EquipmentItem? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    Text("装備 & ガチャ")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    Text("ダイヤ: \(progress.data.gems)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.cyan)
                }

                // Gacha button
                Button(action: {
                    if let item = progress.pullSupplyBox() {
                        lastPulled = item
                    }
                }) {
                    HStack {
                        Image(systemName: "shippingbox.fill")
                            .font(.system(size: 22))
                        VStack(alignment: .leading) {
                            Text("サイバー補給箱を引く")
                                .font(.system(size: 15, weight: .black))
                            Text("ダイヤ 150 • レジェンド装備獲得のチャンス")
                                .font(.system(size: 11))
                        }
                        Spacer()
                        Image(systemName: "sparkles")
                    }
                    .foregroundColor(.black)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing))
                    )
                }

                if let pulled = lastPulled {
                    HStack {
                        Text("獲得: [\(pulled.rarity.title)] \(pulled.name)")
                            .font(.system(size: 13, weight: .black))
                            .foregroundColor(pulled.rarity.color)
                        Spacer()
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(pulled.rarity.color.opacity(0.15)))
                }

                // Equipped slots
                HStack(spacing: 10) {
                    ForEach(EquipmentSlot.allCases) { slot in
                        let eq = progress.equippedItem(for: slot)
                        VStack(spacing: 6) {
                            Image(systemName: slot.icon)
                                .font(.system(size: 20))
                                .foregroundColor(eq?.rarity.color ?? .gray)
                            Text(slot.name)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white.opacity(0.7))
                            Text(eq?.name ?? "未装備")
                                .font(.system(size: 11, weight: .black))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            if let eq = eq {
                                Text("Lv.\(eq.level)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.cyan)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.white.opacity(0.06))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke((eq?.rarity.color ?? .gray).opacity(0.5), lineWidth: 1.5))
                        )
                    }
                }

                // Inventory list
                VStack(alignment: .leading, spacing: 10) {
                    Text("所持装備")
                        .font(.system(size: 14, weight: .black))
                        .foregroundColor(.white.opacity(0.8))

                    ForEach(progress.data.equipmentInventory) { item in
                        let isEquipped = progress.equippedItem(for: item.slot)?.id == item.id
                        HStack(spacing: 12) {
                            Image(systemName: item.slot.icon)
                                .font(.system(size: 20))
                                .foregroundColor(item.rarity.color)
                                .frame(width: 40, height: 40)
                                .background(RoundedRectangle(cornerRadius: 10).fill(item.rarity.color.opacity(0.18)))

                            VStack(alignment: .leading, spacing: 2) {
                                Text("[\(item.rarity.title)] \(item.name) Lv.\(item.level)")
                                    .font(.system(size: 13, weight: .black))
                                    .foregroundColor(.white)
                                Text("ATK +\(item.effectiveATK)  HP +\(item.effectiveHP)")
                                    .font(.system(size: 11))
                                    .foregroundColor(.white.opacity(0.7))
                            }
                            Spacer()

                            VStack(spacing: 5) {
                                Button(action: { progress.equip(item) }) {
                                    Text(isEquipped ? "装備中" : "装備")
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundColor(isEquipped ? .black : .white)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(isEquipped ? Color.cyan : Color.white.opacity(0.18)))
                                }
                                Button(action: { _ = progress.upgradeEquipment(item) }) {
                                    Text("\(item.upgradeCostCoins)G")
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundColor(.black)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(Color.yellow))
                                }
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.05)))
                    }
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.04, green: 0.07, blue: 0.16).ignoresSafeArea())
    }
}

struct TalentsView: View {
    @EnvironmentObject var progress: PlayerProgressStore

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Text("タレント強化")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    Text("コイン: \(progress.data.coins)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.yellow)
                }

                ForEach(TalentID.allCases) { talent in
                    let lvl = progress.talentLevel(talent)
                    let cost = progress.talentCost(talent)
                    let isMax = lvl >= talent.maxLevel
                    HStack(spacing: 14) {
                        Image(systemName: talent.icon)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(talent.accentColor)
                            .frame(width: 48, height: 48)
                            .background(RoundedRectangle(cornerRadius: 12).fill(talent.accentColor.opacity(0.18)))

                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(talent.name)  Lv.\(lvl)/\(talent.maxLevel)")
                                .font(.system(size: 15, weight: .black))
                                .foregroundColor(.white)
                            Text(talent.description)
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.75))
                        }
                        Spacer()

                        Button(action: { _ = progress.upgradeTalent(talent) }) {
                            Text(isMax ? "MAX" : "\(cost)G")
                                .font(.system(size: 12, weight: .black))
                                .foregroundColor(.black)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(isMax ? Color.gray : Color.yellow))
                        }
                        .disabled(isMax)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.04, green: 0.07, blue: 0.16).ignoresSafeArea())
    }
}

struct AchievementsAndSettingsView: View {
    @EnvironmentObject var progress: PlayerProgressStore

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("実績 & 設定")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 10) {
                    Toggle("サウンド効果", isOn: $progress.data.soundEnabled)
                        .onChange(of: progress.data.soundEnabled) { _ in progress.save() }
                    Toggle("触覚フィードバック", isOn: $progress.data.hapticsEnabled)
                        .onChange(of: progress.data.hapticsEnabled) { _ in progress.save() }
                    Toggle("ダメージ数値表示", isOn: $progress.data.damageNumbersEnabled)
                        .onChange(of: progress.data.damageNumbersEnabled) { _ in progress.save() }
                }
                .tint(.cyan)
                .foregroundColor(.white)
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))

                VStack(alignment: .leading, spacing: 10) {
                    Text("実績ミッション")
                        .font(.system(size: 15, weight: .black))
                        .foregroundColor(.white)

                    ForEach(AchievementID.allCases) { ach in
                        let done = progress.data.completedAchievements.contains(ach.rawValue)
                        let claimed = progress.data.claimedAchievements.contains(ach.rawValue)
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(ach.title)
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundColor(.white)
                                Text(ach.description)
                                    .font(.system(size: 11))
                                    .foregroundColor(.white.opacity(0.72))
                            }
                            Spacer()
                            if claimed {
                                Text("受取済")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.gray)
                            } else if done {
                                Button(action: { _ = progress.claimAchievement(ach) }) {
                                    Text("+\(ach.rewardGems)ダイヤ")
                                        .font(.system(size: 11, weight: .black))
                                        .foregroundColor(.black)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(Color.cyan))
                                }
                            } else {
                                Text("未達成")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white.opacity(0.45))
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.05)))
                    }
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.04, green: 0.07, blue: 0.16).ignoresSafeArea())
    }
}
