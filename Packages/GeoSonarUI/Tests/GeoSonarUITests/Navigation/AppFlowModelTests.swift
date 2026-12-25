import Testing
import Foundation
import CoreLocation
import GeoSonarCore
@testable import GeoSonarUI

@Suite("AppFlowModel Tests")
@MainActor
struct AppFlowModelTests {

    private func makeMap(name: String = "テスト公園") -> TreasureMap {
        TreasureMap(
            id: UUID(),
            name: name,
            description: "テスト用の地図",
            region: MapRegion(
                center: CLLocationCoordinate2D(latitude: 35.7148, longitude: 139.7753),
                span: MapSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ),
            treasures: [],
            difficulty: .easy
        )
    }

    private func makeSession(for map: TreasureMap) -> GameSession {
        GameSession(
            id: UUID(),
            mapId: map.id,
            startTime: Date(),
            discoveredTreasures: Set<UUID>(),
            totalPoints: 0,
            isActive: true
        )
    }

    @Test("起動直後は起動画面にいて、設定は閉じている")
    func startsAtLaunchScreen() {
        let flow = AppFlowModel()
        #expect(flow.path.isEmpty)
        #expect(flow.isShowingSettings == false)
    }

    @Test("宝探しを始めると地図選択に進む")
    func startHuntOpensMapSelection() {
        let flow = AppFlowModel()
        flow.startHunt()
        #expect(flow.path == [.mapSelection])
    }

    @Test("地図を選ぶと、地図選択の上に探索が積まれる")
    func selectingMapOpensExploration() {
        let flow = AppFlowModel()
        let map = makeMap()
        let session = makeSession(for: map)
        flow.startHunt()
        flow.beginExploration(map: map, session: session)
        #expect(flow.path == [.mapSelection, .exploration(ExplorationTarget(map: map, session: session))])
    }

    @Test("探索が二重に積まれない（続けて別の地図を選んでも 1 枚だけ）")
    func explorationIsNotStackedTwice() {
        let flow = AppFlowModel()
        let first = makeMap(name: "上野")
        let second = makeMap(name: "新宿御苑")
        let secondSession = makeSession(for: second)
        flow.startHunt()
        flow.beginExploration(map: first, session: makeSession(for: first))
        flow.beginExploration(map: second, session: secondSession)
        #expect(flow.path == [.mapSelection, .exploration(ExplorationTarget(map: second, session: secondSession))])
    }

    @Test("地図選択を通らずに探索を開いても、戻ると地図選択になる")
    func explorationWithoutMapSelectionStillGoesBackToMaps() {
        let flow = AppFlowModel()
        let map = makeMap()
        let session = makeSession(for: map)
        flow.beginExploration(map: map, session: session)
        #expect(flow.path.first == .mapSelection)
        #expect(flow.path.count == 2)
    }

    @Test("設定を開ける")
    func showSettings() {
        let flow = AppFlowModel()
        flow.showSettings()
        #expect(flow.isShowingSettings)
    }

    @Test("起動画面に戻ると行き先が空になる")
    func returnToStartClearsPath() {
        let flow = AppFlowModel()
        flow.startHunt()
        flow.returnToStart()
        #expect(flow.path.isEmpty)
    }

    @Test("遊び方を開くと、設定のシートは閉じる（#10）")
    func showTutorialClosesSettings() {
        let flow = AppFlowModel()
        flow.showSettings()
        flow.showTutorial()
        #expect(flow.isShowingTutorial)
        #expect(!flow.isShowingSettings)
    }

    @Test("遊び方を閉じても、行き先はそのまま（起動画面に戻る）")
    func finishTutorialKeepsPath() {
        let flow = AppFlowModel()
        flow.showTutorial()
        flow.finishTutorial()
        #expect(!flow.isShowingTutorial)
        #expect(flow.path.isEmpty)
    }
}
