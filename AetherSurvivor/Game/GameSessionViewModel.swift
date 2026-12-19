import Foundation
import Combine

@MainActor
final class GameSessionViewModel: ObservableObject {
    @Published var hp: Double = 100
    @Published var maxHP: Double = 100
    @Published var exp: Double = 0
    @Published var expToNext: Double = 40
    @Published var level: Int = 1
    @Published var kills: Int = 0
    @Published var coinsEarned: Int = 0
    @Published var gemsEarned: Int = 0
    @Published var elapsedTime: TimeInterval = 0
    @Published var targetDuration: TimeInterval = 180
    @Published var combo: Int = 0
    @Published var maxCombo: Int = 0
    @Published var overdriveCharge: Double = 0 // 0...100
    @Published var overdriveActive: Bool = false
    @Published var dashCooldownProgress: Double = 1.0 // 1.0 = ready
    @Published var isPaused: Bool = false
    @Published var isShowingLevelUp: Bool = false
    @Published var levelUpChoices: [SkillChoice] = []
    @Published var activeWeapons: [WeaponID: Int] = [:]
    @Published var evolvedWeapons: Set<WeaponID> = []
    @Published var activePassives: [PassiveID: Int] = [:]
    @Published var bossName: String? = nil
    @Published var bossHPFraction: Double = 0
    @Published var bannerMessage: String? = nil
    @Published var runSummary: RunSummary? = nil
    @Published var waveNumber: Int = 1
    @Published var bossesDefeated: Int = 0

    let mode: GameMode
    let stage: StageID
    let hero: HeroID

    weak var sceneDelegate: SurvivorSceneDelegate?

    init(mode: GameMode, stage: StageID, hero: HeroID) {
        self.mode = mode
        self.stage = stage
        self.hero = hero
        switch mode {
        case .campaign: self.targetDuration = 180
        case .blitz: self.targetDuration = 180
        case .bossRush: self.targetDuration = 240
        case .endless: self.targetDuration = 0
        }
    }

    func chooseSkill(_ choice: SkillChoice) {
        isShowingLevelUp = false
        levelUpChoices = []
        sceneDelegate?.applySkillChoice(choice)
    }

    func togglePause() {
        guard !isShowingLevelUp, runSummary == nil else { return }
        isPaused.toggle()
        sceneDelegate?.setGamePaused(isPaused)
    }

    func triggerDash() {
        sceneDelegate?.performDash()
    }

    func triggerOverdrive() {
        sceneDelegate?.performOverdrive()
    }

    func forceQuitRun() {
        sceneDelegate?.finishRunEarly()
    }

    func showBanner(_ text: String, duration: TimeInterval = 2.0) {
        bannerMessage = text
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            await MainActor.run {
                if self?.bannerMessage == text {
                    self?.bannerMessage = nil
                }
            }
        }
    }
}

protocol SurvivorSceneDelegate: AnyObject {
    func applySkillChoice(_ choice: SkillChoice)
    func setGamePaused(_ paused: Bool)
    func performDash()
    func performOverdrive()
    func finishRunEarly()
}
