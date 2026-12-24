import Testing
import Foundation
import CoreLocation
import GeoSonarCore
import GeoSonarTesting
@testable import GeoSonarUI

/// 位置・向き・許可の変化で計算し直すこと（#6）と、目当ての宝を入れ替えないこと（#10）のテスト。
/// ExplorationViewModelTests が SwiftLint の長さの上限（500 行）を超えたので分けた
@Suite("ExplorationViewModel Live Update Tests")
struct ExplorationViewModelLiveUpdateTests {
    
    private func createTestTreasure() -> Treasure {
        return Treasure(
            id: UUID(),
            coordinate: CLLocationCoordinate2D(latitude: 35.7148, longitude: 139.7753),
            name: "Test Treasure",
            description: "A test treasure",
            points: 100,
            discoveryRadius: 10.0
        )
    }

    private func createTestGameSession() -> GameSession {
        return GameSession(
            id: UUID(),
            mapId: UUID(),
            startTime: Date(),
            discoveredTreasures: Set<UUID>(),
            totalPoints: 0,
            isActive: true
        )
    }

    private func createTestTreasureMap() -> TreasureMap {
        let treasure = createTestTreasure()
        return TreasureMap(
            id: UUID(),
            name: "Test Map",
            description: "A test treasure map",
            region: MapRegion(
                center: CLLocationCoordinate2D(latitude: 35.7148, longitude: 139.7753),
                span: MapSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ),
            treasures: [treasure],
            difficulty: .easy
        )
    }

    /// 位置の知らせから計算し直しまでは Task 1 つ分遅れるので、条件が満たされるまで最大 1 秒待つ
    @MainActor
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<100 {
            if condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
    }
    
    // MARK: - 位置・向きの更新で計算し直す（#6）
    
    @MainActor
    private func makeViewModel(
        locationService: MockLocationService,
        explorationService: MockExplorationService,
        map: TreasureMap
    ) -> ExplorationViewModel {
        ExplorationViewModel(
            gameSession: createTestGameSession(),
            treasureMap: map,
            gameSettings: .default,
            locationService: locationService,
            explorationService: explorationService,
            feedbackService: MockFeedbackService(),
            progressRepository: MockGameProgressRepository()
        )
    }
    
    @Test("歩いて位置が変わるたびに、距離が出し直される")
    @MainActor
    func distanceFollowsLocation() async throws {
        let location = MockLocationService()
        let exploration = MockExplorationService()
        let map = createTestTreasureMap()
        exploration.mockNearestTreasure = map.treasures.first
        let viewModel = makeViewModel(locationService: location, explorationService: exploration, map: map)
        
        exploration.mockDistance = 143
        location.simulateLocationUpdate(CLLocation(latitude: 35.7140, longitude: 139.7750))
        await waitUntil { viewModel.distanceToTreasure == 143 }
        #expect(viewModel.distanceToTreasure == 143)
        
        exploration.mockDistance = 80
        exploration.mockDirection = 200
        location.simulateLocationUpdate(CLLocation(latitude: 35.7144, longitude: 139.7751))
        await waitUntil { viewModel.distanceToTreasure == 80 }
        #expect(viewModel.distanceToTreasure == 80)
        #expect(viewModel.directionToTreasure == 200)
    }
    
    @Test("1 回の位置の更新では、計算は 1 回だけ")
    @MainActor
    func oneUpdateRecalculatesOnce() async throws {
        let location = MockLocationService()
        let exploration = MockExplorationService()
        let map = createTestTreasureMap()
        exploration.mockNearestTreasure = map.treasures.first
        exploration.mockDistance = 50
        // 画面が持っている間だけ知らせを受けるので、テストの終わりまで持っておく
        let viewModel = makeViewModel(locationService: location, explorationService: exploration, map: map)
        
        location.simulateLocationUpdate(CLLocation(latitude: 35.7140, longitude: 139.7750))
        await waitUntil { !exploration.calculateDistanceCalls.isEmpty }
        try await Task.sleep(for: .milliseconds(50))
        #expect(exploration.calculateDistanceCalls.count == 1)
        withExtendedLifetime(viewModel) {}
    }
    
    @Test("端末の向きが変わると、向きが画面に渡る")
    @MainActor
    func headingFollowsDevice() async throws {
        let location = MockLocationService()
        let viewModel = makeViewModel(
            locationService: location,
            explorationService: MockExplorationService(),
            map: createTestTreasureMap()
        )
        #expect(viewModel.deviceHeading == nil)
        
        location.simulateHeadingUpdate(120)
        await waitUntil { viewModel.deviceHeading == 120 }
        #expect(viewModel.deviceHeading == 120)
    }
    
    @Test("位置の許可があとから出たら、そこで追跡を始める")
    @MainActor
    func startsTrackingWhenPermissionArrivesLate() async throws {
        let location = MockLocationService()
        location.grantsPermissionOnRequest = false
        let viewModel = makeViewModel(
            locationService: location,
            explorationService: MockExplorationService(),
            map: createTestTreasureMap()
        )
        
        await viewModel.startLocationTracking()
        #expect(location.isLocationUpdating == false)
        
        #if os(iOS)
        location.simulateAuthorizationChange(.authorizedWhenInUse)
        #else
        location.simulateAuthorizationChange(.authorizedAlways)
        #endif
        await waitUntil { location.isLocationUpdating }
        #expect(location.isLocationUpdating)
    }
    
    @Test("追跡をやめた後に許可が変わっても、勝手に始めない")
    @MainActor
    func doesNotRestartAfterStop() async throws {
        let location = MockLocationService()
        location.grantsPermissionOnRequest = false
        let viewModel = makeViewModel(
            locationService: location,
            explorationService: MockExplorationService(),
            map: createTestTreasureMap()
        )
        
        await viewModel.startLocationTracking()
        viewModel.stopLocationTracking()
        #if os(iOS)
        location.simulateAuthorizationChange(.authorizedWhenInUse)
        #else
        location.simulateAuthorizationChange(.authorizedAlways)
        #endif
        try await Task.sleep(for: .milliseconds(100))
        #expect(location.isLocationUpdating == false)
    }
    
    // MARK: - 同じくらいの距離の宝で針がぶれない（#10）
    
    @Test("近さがほぼ同じ宝に入れ替わらず、10m 以上近くなったら切り替える")
    @MainActor
    func targetDoesNotFlipBetweenNearlyEqualTreasures() async throws {
        let north = Treasure(
            id: UUID(),
            coordinate: CLLocationCoordinate2D(latitude: 35.001, longitude: 139.0),
            name: "北の宝", description: "", points: 100, discoveryRadius: 10.0
        )
        let south = Treasure(
            id: UUID(),
            coordinate: CLLocationCoordinate2D(latitude: 34.999, longitude: 139.0),
            name: "南の宝", description: "", points: 100, discoveryRadius: 10.0
        )
        let map = TreasureMap(
            id: UUID(), name: "テスト", description: "",
            region: MapRegion(
                center: CLLocationCoordinate2D(latitude: 35.0, longitude: 139.0),
                span: MapSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ),
            treasures: [north, south], difficulty: .easy
        )
        let location = MockLocationService()
        let viewModel = ExplorationViewModel(
            gameSession: createTestGameSession(),
            treasureMap: map,
            gameSettings: .default,
            locationService: location,
            explorationService: ExplorationService(),
            feedbackService: MockFeedbackService(),
            progressRepository: MockGameProgressRepository()
        )
        
        // 少し南: 南の宝が近い（約 109m と 113m）
        location.simulateLocationUpdate(CLLocation(latitude: 34.99998, longitude: 139.0))
        await viewModel.handleLocationUpdate()
        #expect(viewModel.nearestTreasure?.id == south.id)
        
        // 少し北へ: 北の宝が約 4m 近くなるが、10m に満たないので南のまま
        location.simulateLocationUpdate(CLLocation(latitude: 35.00002, longitude: 139.0))
        await viewModel.handleLocationUpdate()
        #expect(viewModel.nearestTreasure?.id == south.id)
        
        // さらに北へ: 北の宝が約 22m 近くなったので切り替える
        location.simulateLocationUpdate(CLLocation(latitude: 35.0001, longitude: 139.0))
        await viewModel.handleLocationUpdate()
        #expect(viewModel.nearestTreasure?.id == north.id)
        #expect(viewModel.distanceToTreasure < 101)
    }
}
