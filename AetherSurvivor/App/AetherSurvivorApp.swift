import SwiftUI

struct ActiveRunConfig: Identifiable {
    let id = UUID()
    let mode: GameMode
    let stage: StageID
    let hero: HeroID
}

@main
struct AetherSurvivorApp: App {
    @StateObject private var progress = PlayerProgressStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(progress)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootTabView: View {
    @EnvironmentObject var progress: PlayerProgressStore
    @State private var activeRun: ActiveRunConfig? = nil
    @State private var selectedTab: Int = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView { mode, stage, hero in
                activeRun = ActiveRunConfig(mode: mode, stage: stage, hero: hero)
            }
            .tabItem {
                Label("出撃", systemImage: "play.circle.fill")
            }
            .tag(0)

            HeroesView()
                .tabItem {
                    Label("ヒーロー", systemImage: "person.3.fill")
                }
                .tag(1)

            GearView()
                .tabItem {
                    Label("装備", systemImage: "shield.fill")
                }
                .tag(2)

            TalentsView()
                .tabItem {
                    Label("強化", systemImage: "bolt.fill")
                }
                .tag(3)

            AchievementsAndSettingsView()
                .tabItem {
                    Label("実績", systemImage: "trophy.fill")
                }
                .badge(progress.claimableAchievementCount())
                .tag(4)
        }
        .tint(.cyan)
        .fullScreenCover(item: $activeRun) { run in
            GameContainerView(mode: run.mode, stage: run.stage, hero: run.hero) {
                activeRun = nil
            }
            .environmentObject(progress)
        }
    }
}
