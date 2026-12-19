import SwiftUI

struct HomeView: View {
    @EnvironmentObject var progress: PlayerProgressStore
    @State private var selectedMode: GameMode = .campaign
    @State private var showDailyToast = false
    let onStartRun: (GameMode, StageID, HeroID) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                headerBar
                heroShowcaseCard
                stageSelector
                modeGrid
                launchButton
                quickStatsRow
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(
            LinearGradient(
                colors: [Color(red: 0.04, green: 0.07, blue: 0.16), Color(red: 0.07, green: 0.04, blue: 0.18)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .overlay(alignment: .top) {
            if showDailyToast {
                Text("デイリーボーナス受取: +250コイン / +50ダイヤ")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color.yellow))
                    .padding(.top, 54)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("エーテルサバイバー")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text("NEON OVERDRIVE EDITION")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.cyan)
            }
            Spacer()
            HStack(spacing: 8) {
                currencyPill(icon: "dollarsign.circle.fill", color: .yellow, value: progress.data.coins)
                currencyPill(icon: "diamond.fill", color: .cyan, value: progress.data.gems)
            }
        }
    }

    private func currencyPill(icon: String, color: Color, value: Int) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(color)
            Text("\(value)")
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.white.opacity(0.1)))
    }

    private var heroShowcaseCard: some View {
        let hero = progress.data.selectedHero
        return HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(hero.accentColor.opacity(0.22))
                    .frame(width: 72, height: 72)
                Circle()
                    .stroke(hero.accentColor, lineWidth: 2.5)
                    .frame(width: 68, height: 68)
                Image(systemName: hero.startingWeapon.icon)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(hero.accentColor)
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(hero.name)
                        .font(.system(size: 18, weight: .black))
                        .foregroundColor(.white)
                    Text(hero.title)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(hero.accentColor)
                }
                Text("初期武器: \(hero.startingWeapon.name)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
                Text("OD: \(hero.overdriveName)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.yellow)
                HStack(spacing: 12) {
                    Text("HP \(Int(progress.computedMaxHP))")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.green)
                    Text("ATK x\(String(format: "%.2f", progress.computedDamageMultiplier))")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.orange)
                }
            }
            Spacer()

            Button(action: {
                progress.dailyBonus()
                withAnimation { showDailyToast = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    withAnimation { showDailyToast = false }
                }
            }) {
                VStack(spacing: 3) {
                    Image(systemName: "gift.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.yellow)
                    Text("報酬")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.yellow.opacity(0.15)))
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(hero.accentColor.opacity(0.35), lineWidth: 1.2))
        )
    }

    private var stageSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ステージ選択")
                .font(.system(size: 13, weight: .black))
                .foregroundColor(.white.opacity(0.8))

            HStack(spacing: 8) {
                ForEach(StageID.allCases) { stage in
                    let isSelected = progress.data.selectedStage == stage
                    let cleared = progress.data.clearedStages.contains(stage.rawValue)
                    Button(action: {
                        progress.data.selectedStage = stage
                        progress.save()
                    }) {
                        VStack(spacing: 4) {
                            HStack(spacing: 3) {
                                Text(stage.name)
                                    .font(.system(size: 12, weight: .black))
                                    .foregroundColor(.white)
                                if cleared {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.system(size: 10))
                                        .foregroundColor(.green)
                                }
                            }
                            Text("報酬 x\(String(format: "%.1f", stage.rewardMultiplier))")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(isSelected ? .cyan : .white.opacity(0.6))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(isSelected ? Color.cyan.opacity(0.22) : Color.white.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(isSelected ? Color.cyan : Color.white.opacity(0.1), lineWidth: 1.5)
                                )
                        )
                    }
                }
            }
        }
    }

    private var modeGrid: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ゲームモード")
                .font(.system(size: 13, weight: .black))
                .foregroundColor(.white.opacity(0.8))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(GameMode.allCases) { mode in
                    let isSelected = selectedMode == mode
                    Button(action: { selectedMode = mode }) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: mode.icon)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(mode.accentColor)
                                Spacer()
                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(mode.accentColor)
                                }
                            }
                            Text(mode.title)
                                .font(.system(size: 15, weight: .black))
                                .foregroundColor(.white)
                            Text(mode.subtitle)
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.72))
                                .lineLimit(2)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(isSelected ? mode.accentColor.opacity(0.2) : Color.white.opacity(0.05))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(isSelected ? mode.accentColor : Color.white.opacity(0.1), lineWidth: isSelected ? 2 : 1)
                                )
                        )
                    }
                }
            }
        }
    }

    private var launchButton: some View {
        Button(action: {
            onStartRun(selectedMode, progress.data.selectedStage, progress.data.selectedHero)
        }) {
            HStack(spacing: 10) {
                Image(systemName: "play.fill")
                    .font(.system(size: 18, weight: .black))
                Text("\(selectedMode.title) に出撃")
                    .font(.system(size: 18, weight: .black, design: .rounded))
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                Capsule()
                    .fill(LinearGradient(colors: [selectedMode.accentColor, .white], startPoint: .leading, endPoint: .trailing))
            )
            .shadow(color: selectedMode.accentColor.opacity(0.55), radius: 14, y: 6)
        }
    }

    private var quickStatsRow: some View {
        HStack(spacing: 10) {
            statBox(title: "総撃破数", value: "\(progress.data.totalKills)", color: .orange)
            statBox(title: "最高コンボ", value: "\(progress.data.bestCombo)", color: .yellow)
            statBox(title: "ブリッツ最高", value: "\(progress.data.bestBlitzKills)", color: .cyan)
        }
    }

    private func statBox(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundColor(color)
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
    }
}
