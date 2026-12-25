import SwiftUI
import GeoSonarCore
import GeoSonarUI

/// 起動画面 → 地図選択 → 探索と、設定のシートをつなぐ（#5）。
/// どこへ進むかは AppFlowModel が持ち、この画面は path を描くだけにする
struct ContentView: View {
    @State private var flow = AppFlowModel()
    @State private var dependencies = AppDependencies()
    @State private var settings: GameSettings = .default
    /// 起動画面の「遊び方」から開いたときは、前に見終わっていても 1 ページ目から見せる
    @State private var tutorialFromHelp = false

    var body: some View {
        NavigationStack(path: $flow.path) {
            StartView(
                onStart: { flow.startHunt() },
                onSettings: { flow.showSettings() },
                onHowToPlay: {
                    tutorialFromHelp = true
                    flow.showTutorial()
                }
            )
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
        .sheet(isPresented: $flow.isShowingSettings, onDismiss: reloadSettings) {
            SettingsView(viewModel: dependencies.makeSettingsViewModel())
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $flow.isShowingTutorial) {
            TutorialView(
                viewModel: dependencies.makeTutorialViewModel(),
                startFromBeginning: tutorialFromHelp,
                onFinish: {
                    tutorialFromHelp = false
                    flow.finishTutorial()
                }
            )
        }
        .task {
            settings = await dependencies.settingsRepository.loadSettings()
            // 初めての起動（と、前回とちゅうで閉じたとき）は遊び方から始める（#10）
            if await dependencies.tutorialService.shouldShowTutorial() {
                flow.showTutorial()
            }
        }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case .mapSelection:
            MapSelectionView(viewModel: dependencies.makeMapSelectionViewModel()) { map, session in
                flow.beginExploration(map: map, session: session)
            }
        case .exploration(let target):
            ExplorationView(
                viewModel: dependencies.makeExplorationViewModel(for: target, settings: settings)
            )
        }
    }

    /// 設定を閉じたら読み直し、次に開く探索へ反映する
    private func reloadSettings() {
        Task {
            settings = await dependencies.settingsRepository.loadSettings()
        }
    }
}

#Preview {
    ContentView()
}
