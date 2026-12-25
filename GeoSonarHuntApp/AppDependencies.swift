import Foundation
import GeoSonarCore
import GeoSonarUI

/// アプリで使う本物のサービスと保存先を 1 か所で作る。
/// 画面ごとの ViewModel はここから作り、位置情報などは 1 つを使い回す（#5）
@MainActor
final class AppDependencies {
    let treasureMapRepository: TreasureMapRepository = LocalTreasureMapRepository()
    let progressRepository: GameProgressRepository = LocalGameProgressRepository()
    let settingsRepository: GameSettingsRepository = LocalGameSettingsRepository()
    let locationService = LocationService()
    let explorationService: ExplorationServiceProtocol = ExplorationService()
    let feedbackService: FeedbackServiceProtocol = FeedbackService()
    let tutorialService: TutorialServiceProtocol = TutorialService()

    func makeMapSelectionViewModel() -> MapSelectionViewModel {
        MapSelectionViewModel(
            treasureMapRepository: treasureMapRepository,
            progressRepository: progressRepository
        )
    }

    func makeExplorationViewModel(for target: ExplorationTarget, settings: GameSettings) -> ExplorationViewModel {
        ExplorationViewModel(
            gameSession: target.session,
            treasureMap: target.map,
            gameSettings: settings,
            locationService: locationService,
            explorationService: explorationService,
            feedbackService: feedbackService,
            progressRepository: progressRepository
        )
    }

    func makeTutorialViewModel() -> TutorialViewModel {
        TutorialViewModel(tutorialService: tutorialService)
    }

    func makeSettingsViewModel() -> SettingsViewModel {
        SettingsViewModel(settingsRepository: settingsRepository)
    }
}
