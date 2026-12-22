import SwiftUI
import GeoSonarCore
import GeoSonarUI

/// 起動画面 → 地図選択 → 探索と、設定のシートをつなぐ（#5）。
/// どこへ進むかは AppFlowModel が持ち、この画面は path を描くだけにする
struct ContentView: View {
    @State private var flow = AppFlowModel()
    @State private var dependencies = AppDependencies()
    @State private var settings: GameSettings = .default

    var body: some View {
        NavigationStack(path: $flow.path) {
            StartView(onStart: { flow.startHunt() }, onSettings: { flow.showSettings() })
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
        .sheet(isPresented: $flow.isShowingSettings, onDismiss: reloadSettings) {
            SettingsView(viewModel: dependencies.makeSettingsViewModel())
                .presentationDragIndicator(.visible)
        }
        .task {
            settings = await dependencies.settingsRepository.loadSettings()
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
