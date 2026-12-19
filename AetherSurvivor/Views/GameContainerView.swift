import SwiftUI
import SpriteKit

struct GameContainerView: View {
    @EnvironmentObject var progress: PlayerProgressStore
    @StateObject private var viewModel: GameSessionViewModel
    @State private var scene: SurvivorScene?
    let onExit: () -> Void

    init(mode: GameMode, stage: StageID, hero: HeroID, onExit: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: GameSessionViewModel(mode: mode, stage: stage, hero: hero))
        self.onExit = onExit
    }

    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.06, blue: 0.14).ignoresSafeArea()

            if let scene = scene {
                SpriteView(scene: scene)
                    .ignoresSafeArea()
            }

            // Top HUD
            VStack(spacing: 8) {
                topBar
                expBar
                if let bossName = viewModel.bossName {
                    bossBar(name: bossName, fraction: viewModel.bossHPFraction)
                }
                if let banner = viewModel.bannerMessage {
                    Text(banner)
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(LinearGradient(colors: [.cyan.opacity(0.85), .purple.opacity(0.85)], startPoint: .leading, endPoint: .trailing))
                        )
                        .shadow(color: .cyan.opacity(0.6), radius: 10)
                        .transition(.scale.combined(with: .opacity))
                }
                Spacer()
                bottomControls
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 16)

            // Combo floating badge
            if viewModel.combo >= 5 {
                VStack {
                    HStack {
                        Spacer()
                        VStack(alignment: .trailing, spacing: 0) {
                            Text("\(viewModel.combo)")
                                .font(.system(size: 32, weight: .black, design: .rounded))
                                .foregroundColor(.yellow)
                            Text("COMBO")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(.white.opacity(0.85))
                        }
                        .padding(.trailing, 18)
                        .padding(.top, 110)
                    }
                    Spacer()
                }
                .allowsHitTesting(false)
            }

            // Overlays
            if viewModel.isShowingLevelUp {
                levelUpOverlay
            } else if viewModel.isPaused && viewModel.runSummary == nil {
                pauseOverlay
            }

            if let summary = viewModel.runSummary {
                resultOverlay(summary: summary)
            }
        }
        .onAppear {
            if scene == nil {
                let s = SurvivorScene(
                    size: UIScreen.main.bounds.size,
                    viewModel: viewModel,
                    progress: progress
                )
                self.scene = s
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            // HP Bar
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("LV.\(viewModel.level)")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundColor(.cyan)
                    Text("HP \(Int(viewModel.hp))/\(Int(viewModel.maxHP))")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                }
                GeometryReader { geo in
                    let frac = max(0, min(1, viewModel.hp / max(1, viewModel.maxHP)))
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.black.opacity(0.55))
                        Capsule()
                            .fill(LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * frac)
                    }
                }
                .frame(height: 8)
            }
            .frame(maxWidth: 135)

            Spacer()

            // Timer
            VStack(spacing: 1) {
                Text(formatTime(displayTime))
                    .font(.system(size: 18, weight: .black, design: .monospaced))
                    .foregroundColor(.white)
                Text("WAVE \(viewModel.waveNumber)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.cyan.opacity(0.9))
            }

            Spacer()

            // Kills & Pause
            HStack(spacing: 8) {
                VStack(alignment: .trailing, spacing: 1) {
                    Label("\(viewModel.kills)", systemImage: "scope")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                    Label("\(viewModel.coinsEarned)", systemImage: "dollarsign.circle.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.yellow)
                }
                Button(action: { viewModel.togglePause() }) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Color.white.opacity(0.16)))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.black.opacity(0.45))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.12), lineWidth: 1))
        )
    }

    private var expBar: some View {
        GeometryReader { geo in
            let frac = max(0, min(1, viewModel.exp / max(1, viewModel.expToNext)))
            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.55))
                Capsule()
                    .fill(LinearGradient(colors: [.cyan, .blue, .purple], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * frac)
            }
        }
        .frame(height: 6)
    }

    private func bossBar(name: String, fraction: Double) -> some View {
        VStack(spacing: 3) {
            Text(name)
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundColor(.red)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.black.opacity(0.65))
                    Capsule()
                        .fill(LinearGradient(colors: [.red, .orange], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * max(0, min(1, fraction)))
                }
            }
            .frame(height: 10)
        }
        .padding(.horizontal, 24)
    }

    private var bottomControls: some View {
        HStack(alignment: .bottom) {
            // Active weapons strip
            HStack(spacing: 6) {
                ForEach(Array(viewModel.activeWeapons.keys).sorted(by: { $0.rawValue < $1.rawValue }), id: \.id) { w in
                    let isEvo = viewModel.evolvedWeapons.contains(w)
                    let lvl = viewModel.activeWeapons[w] ?? 1
                    ZStack(alignment: .bottomTrailing) {
                        Image(systemName: w.icon)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(isEvo ? .yellow : w.accentColor)
                            .frame(width: 34, height: 34)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.black.opacity(0.6))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(isEvo ? Color.yellow : w.accentColor.opacity(0.6), lineWidth: isEvo ? 2 : 1)
                                    )
                            )
                        Text(isEvo ? "E" : "\(lvl)")
                            .font(.system(size: 9, weight: .black))
                            .foregroundColor(.white)
                            .padding(2)
                    }
                }
            }

            Spacer()

            // Dash & Overdrive buttons
            HStack(spacing: 12) {
                Button(action: { viewModel.triggerDash() }) {
                    ZStack {
                        Circle()
                            .fill(Color.black.opacity(0.6))
                            .frame(width: 58, height: 58)
                        Circle()
                            .trim(from: 0, to: CGFloat(viewModel.dashCooldownProgress))
                            .stroke(Color.cyan, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 54, height: 54)
                        VStack(spacing: 1) {
                            Image(systemName: "wind")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(viewModel.dashCooldownProgress >= 0.99 ? .cyan : .gray)
                            Text("DASH")
                                .font(.system(size: 8, weight: .black))
                                .foregroundColor(.white.opacity(0.85))
                        }
                    }
                }

                Button(action: { viewModel.triggerOverdrive() }) {
                    let ready = viewModel.overdriveCharge >= 100
                    ZStack {
                        Circle()
                            .fill(ready ? LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom) : LinearGradient(colors: [.black.opacity(0.6), .black.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                            .frame(width: 66, height: 66)
                        Circle()
                            .trim(from: 0, to: CGFloat(viewModel.overdriveCharge / 100.0))
                            .stroke(ready ? Color.white : Color.purple, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 62, height: 62)
                        VStack(spacing: 1) {
                            Image(systemName: "bolt.circle.fill")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(ready ? .black : .purple)
                            Text(ready ? "MAX!" : "\(Int(viewModel.overdriveCharge))%")
                                .font(.system(size: 9, weight: .black))
                                .foregroundColor(ready ? .black : .white)
                        }
                    }
                    .shadow(color: ready ? .orange.opacity(0.8) : .clear, radius: 12)
                }
            }
        }
    }

    private var levelUpOverlay: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("LEVEL UP!")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.yellow)
                Text("スキルを1つ選択")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.8))

                VStack(spacing: 12) {
                    ForEach(viewModel.levelUpChoices) { choice in
                        Button(action: { viewModel.chooseSkill(choice) }) {
                            HStack(spacing: 14) {
                                Image(systemName: choice.icon)
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(choice.accentColor)
                                    .frame(width: 48, height: 48)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(choice.accentColor.opacity(0.18)))

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(choice.title)
                                            .font(.system(size: 16, weight: .black))
                                            .foregroundColor(.white)
                                        Spacer()
                                        Text(choice.badge)
                                            .font(.system(size: 11, weight: .black))
                                            .foregroundColor(choice.isEvo ? .black : .white)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Capsule().fill(choice.isEvo ? Color.yellow : choice.accentColor.opacity(0.6)))
                                    }
                                    Text(choice.description)
                                        .font(.system(size: 12))
                                        .foregroundColor(.white.opacity(0.8))
                                        .multilineTextAlignment(.leading)
                                }
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color(red: 0.1, green: 0.13, blue: 0.24))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(choice.isEvo ? Color.yellow : choice.accentColor.opacity(0.5), lineWidth: choice.isEvo ? 2.5 : 1.2)
                                    )
                            )
                        }
                    }
                }
                .padding(.horizontal, 18)
            }
        }
    }

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: 18) {
                Text("PAUSED")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(.white)

                Button(action: { viewModel.togglePause() }) {
                    Text("戦闘を再開")
                        .font(.system(size: 16, weight: .black))
                        .foregroundColor(.black)
                        .frame(width: 220, height: 48)
                        .background(Capsule().fill(Color.cyan))
                }

                Button(action: { viewModel.forceQuitRun() }) {
                    Text("リタイアして終了")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 220, height: 46)
                        .background(Capsule().fill(Color.red.opacity(0.75)))
                }
            }
            .padding(28)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color(red: 0.08, green: 0.11, blue: 0.21)))
        }
    }

    private func resultOverlay(summary: RunSummary) -> some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(summary.victory ? "VICTORY!" : "MISSION END")
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundColor(summary.victory ? .yellow : .cyan)

                if summary.isNewRecord {
                    Text("★ NEW RECORD ★")
                        .font(.system(size: 13, weight: .black))
                        .foregroundColor(.orange)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.orange.opacity(0.2)))
                }

                VStack(spacing: 10) {
                    resultRow("モード", "\(summary.mode.title) / \(summary.stage.name)")
                    resultRow("生存時間", formatTime(summary.elapsedTime))
                    resultRow("撃破数", "\(summary.kills)")
                    resultRow("最大コンボ", "\(summary.maxCombo)")
                    resultRow("到達レベル", "Lv.\(summary.levelReached)")
                    resultRow("EVO進化回数", "\(summary.evolutionsAchieved)")
                    resultRow("獲得コイン", "+\(summary.coinsEarned)")
                    resultRow("獲得ダイヤ", "+\(summary.gemsEarned)")
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))

                Button(action: { onExit() }) {
                    Text("ロビーへ戻る")
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Capsule().fill(LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing)))
                }
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color(red: 0.08, green: 0.1, blue: 0.2))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.cyan.opacity(0.4), lineWidth: 1.5))
            )
            .padding(.horizontal, 24)
        }
    }

    private func resultRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(0.75))
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
    }

    private var displayTime: TimeInterval {
        if viewModel.targetDuration > 0 {
            return max(0, viewModel.targetDuration - viewModel.elapsedTime)
        }
        return viewModel.elapsedTime
    }

    private func formatTime(_ t: TimeInterval) -> String {
        let total = max(0, Int(t))
        let m = total / 60
        let s = total % 60
        return String(format: "%02d:%02d", m, s)
    }
}
