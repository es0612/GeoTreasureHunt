import Foundation
import CoreLocation
import Combine
import GeoSonarCore

/// ViewModel for managing treasure exploration and real-time location tracking
@available(iOS 17.0, macOS 14.0, *)
@Observable
@MainActor
public final class ExplorationViewModel: Sendable {
    
    // MARK: - Dependencies
    
    private let locationService: any LocationServiceProtocol
    private let explorationService: ExplorationServiceProtocol
    private let feedbackService: FeedbackServiceProtocol
    private let progressRepository: GameProgressRepository
    private let errorHandler: ErrorHandler
    
    // MARK: - Game State
    
    public private(set) var currentSession: GameSession
    public private(set) var treasureMap: TreasureMap
    public private(set) var gameSettings: GameSettings
    
    // MARK: - Exploration State
    
    public private(set) var currentMode: ExplorationMode = .dowsing
    public private(set) var nearestTreasure: Treasure?
    public private(set) var directionToTreasure: Double = 0.0
    public private(set) var distanceToTreasure: Double = 0.0
    /// 端末が向いている方角（北から時計回りの度）。取れないときは nil で、針は北が上のまま
    public private(set) var deviceHeading: Double?
    
    // MARK: - UI State
    
    public private(set) var isLocationPermissionGranted: Bool = false
    public private(set) var errorMessage: String?
    public var currentError: GameError? { errorHandler.currentError }
    public var isShowingError: Bool { errorHandler.isShowingError }
    
    // MARK: - Private Properties
    
    private var cancellables = Set<AnyCancellable>()
    /// 探索画面が位置の追跡を始めたか。許可があとから出たときに、ここを見て追跡を始め直す
    private var isTrackingRequested = false
    /// 変更の知らせがまとめて来ても、計算し直すのは 1 回にする
    private var isRecalculationScheduled = false
    
    // MARK: - Initialization
    
    public init(
        gameSession: GameSession,
        treasureMap: TreasureMap,
        gameSettings: GameSettings,
        locationService: any LocationServiceProtocol,
        explorationService: ExplorationServiceProtocol,
        feedbackService: FeedbackServiceProtocol,
        progressRepository: GameProgressRepository,
        errorHandler: ErrorHandler = ErrorHandler()
    ) {
        self.currentSession = gameSession
        self.treasureMap = treasureMap
        self.gameSettings = gameSettings
        self.locationService = locationService
        self.explorationService = explorationService
        self.feedbackService = feedbackService
        self.progressRepository = progressRepository
        self.errorHandler = errorHandler
        
        setupLocationObservation()
    }
    
    // MARK: - Public Methods
    
    /// Switches the exploration mode between dowsing and sonar
    /// - Parameter mode: The exploration mode to switch to
    public func switchMode(to mode: ExplorationMode) {
        currentMode = mode
    }
    
    /// Sends a sonar ping and provides distance-based feedback
    /// - Returns: True if sonar ping was successful, false otherwise
    public func sendSonarPing() async -> Bool {
        guard let currentLocation = locationService.currentLocation,
              let nearestTreasure = nearestTreasure else {
            return false
        }
        
        let distance = explorationService.calculateDistance(
            from: currentLocation,
            to: nearestTreasure.coordinate
        )
        
        return await feedbackService.provideSonarFeedback(
            distance: distance,
            settings: gameSettings
        )
    }
    
    /// Checks if any treasure can be discovered from the current location
    /// - Returns: The discovered treasure, or nil if none discovered
    public func checkForTreasureDiscovery() async -> Treasure? {
        guard let currentLocation = locationService.currentLocation else {
            return nil
        }
        
        // Filter out already discovered treasures
        let undiscoveredTreasures = treasureMap.treasures.filter { treasure in
            !currentSession.discoveredTreasures.contains(treasure.id)
        }
        
        guard let discoveredTreasure = explorationService.checkTreasureDiscovery(
            userLocation: currentLocation,
            treasures: undiscoveredTreasures
        ) else {
            return nil
        }
        
        // Check if this treasure was already discovered (double-check)
        guard !currentSession.discoveredTreasures.contains(discoveredTreasure.id) else {
            return nil
        }
        
        // Update session with discovered treasure
        let wasNewDiscovery = currentSession.discoverTreasure(
            discoveredTreasure.id,
            points: discoveredTreasure.points
        )
        
        if wasNewDiscovery {
            // Save progress
            do {
                try await progressRepository.saveProgress(currentSession)
            } catch {
                await handleError(.dataCorruption("進捗の保存に失敗しました"))
            }
            
            return discoveredTreasure
        }
        
        return nil
    }
    
    /// Starts location tracking and requests permission if needed
    public func startLocationTracking() async {
        isTrackingRequested = true
        // Check current authorization status
        updateLocationPermissionStatus()
        
        if !isLocationPermissionGranted {
            locationService.requestLocationPermission()
            // Wait a bit for permission to be processed
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
            updateLocationPermissionStatus()
        }
        
        if isLocationPermissionGranted {
            do {
                try locationService.startLocationUpdates()
            } catch let error as LocationServiceError {
                switch error {
                case .serviceUnavailable:
                    await handleError(.locationServiceUnavailable)
                case .permissionDenied:
                    await handleError(.locationPermissionDenied)
                case .gpsSignalWeak:
                    await handleError(.gpsSignalWeak)
                case .locationUpdateFailed:
                    await handleError(.gpsSignalWeak)
                }
            } catch {
                await handleError(.unexpectedError("位置情報の取得を開始できませんでした"))
            }
        } else {
            await handleError(.locationPermissionDenied)
        }
    }
    
    /// Stops location tracking
    public func stopLocationTracking() {
        isTrackingRequested = false
        locationService.stopLocationUpdates()
    }
    
    /// Handles location updates and recalculates treasure information
    public func handleLocationUpdate() async {
        deviceHeading = locationService.currentHeading
        guard let currentLocation = locationService.currentLocation else {
            nearestTreasure = nil
            directionToTreasure = 0.0
            distanceToTreasure = 0.0
            return
        }
        
        // Filter out discovered treasures
        let undiscoveredTreasures = treasureMap.treasures.filter { treasure in
            !currentSession.discoveredTreasures.contains(treasure.id)
        }
        
        // Find nearest undiscovered treasure
        guard let nearest = explorationService.findNearestTreasure(
            from: currentLocation,
            in: undiscoveredTreasures
        ) else {
            nearestTreasure = nil
            directionToTreasure = 0.0
            distanceToTreasure = 0.0
            return
        }
        
        let target = keepCurrentTargetIfClose(candidate: nearest, from: currentLocation, among: undiscoveredTreasures)
        nearestTreasure = target
        
        // Calculate distance and direction
        distanceToTreasure = explorationService.calculateDistance(
            from: currentLocation,
            to: target.coordinate
        )
        
        directionToTreasure = explorationService.calculateDirection(
            from: currentLocation,
            to: target.coordinate
        )
    }
    
    /// 今追いかけている宝より、新しい候補が `targetSwitchMargin` m 以上近くなるまでは目当てを変えない。
    /// 上野の中心では 2 つの宝がどちらも 143.2m で並び、少し動くだけで針が反対を向いていた（#10）
    public static let targetSwitchMargin: Double = 10.0
    
    private func keepCurrentTargetIfClose(
        candidate: Treasure,
        from location: CLLocation,
        among undiscovered: [Treasure]
    ) -> Treasure {
        guard let current = nearestTreasure,
              current.id != candidate.id,
              undiscovered.contains(where: { $0.id == current.id }) else {
            return candidate
        }
        let currentDistance = explorationService.calculateDistance(from: location, to: current.coordinate)
        let candidateDistance = explorationService.calculateDistance(from: location, to: candidate.coordinate)
        return candidateDistance + Self.targetSwitchMargin <= currentDistance ? candidate : current
    }
    
    /// Updates game settings
    /// - Parameter settings: New game settings
    public func updateGameSettings(_ settings: GameSettings) {
        gameSettings = settings
    }
    
    /// Clears any error message
    public func clearError() {
        errorMessage = nil
        Task {
            await errorHandler.clearError()
        }
    }
    
    /// Handles errors with automatic recovery attempts
    public func handleError(_ error: GameError) async {
        await errorHandler.handle(error)
    }
    
    /// Retries the last failed operation
    public func retryLastOperation() async {
        guard let currentError = errorHandler.currentError else { return }
        
        switch currentError {
        case .locationPermissionDenied, .locationServiceUnavailable:
            await startLocationTracking()
        case .gpsSignalWeak:
            await handleLocationUpdate()
        case .compassUnavailable:
            // Switch to sonar mode as fallback
            switchMode(to: .sonar)
            await errorHandler.clearError()
        case .audioServiceUnavailable, .hapticServiceUnavailable:
            // Try to reinitialize feedback service
            // This would be implemented in the actual feedback service
            await errorHandler.clearError()
        default:
            // For other errors, just clear and continue
            await errorHandler.clearError()
        }
    }
    
    // MARK: - Private Methods
    
    private func setupLocationObservation() {
        observeChanges(of: locationService)
    }
    
    /// 位置・向き・許可が変わるたびに、距離と方角を計算し直す（#6）。
    /// objectWillChange は値が入る前に届くので、Task で 1 回待ってから読む
    private func observeChanges<Service: LocationServiceProtocol>(of service: Service) {
        service.objectWillChange
            .sink { [weak self] _ in
                self?.scheduleRecalculation()
            }
            .store(in: &cancellables)
    }
    
    /// 位置を 1 回受け取ると currentLocation と isGPSSignalWeak の 2 つが変わるので、まとめて 1 回にする
    private func scheduleRecalculation() {
        guard !isRecalculationScheduled else { return }
        isRecalculationScheduled = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.isRecalculationScheduled = false
            await self.handleLocationServiceChange()
        }
    }
    
    private func handleLocationServiceChange() async {
        // 許可の確認に 0.5 秒より長くかかったときは、許可が出たここで追跡を始める
        if isTrackingRequested && !locationService.isLocationUpdating {
            updateLocationPermissionStatus()
            if isLocationPermissionGranted {
                try? locationService.startLocationUpdates()
                if locationService.isLocationUpdating, currentError == .locationPermissionDenied {
                    await errorHandler.clearError()
                }
            }
        }
        await handleLocationUpdate()
    }
    
    private func updateLocationPermissionStatus() {
        #if os(iOS)
        isLocationPermissionGranted = locationService.authorizationStatus == .authorizedWhenInUse ||
                                     locationService.authorizationStatus == .authorizedAlways
        #else
        isLocationPermissionGranted = locationService.authorizationStatus == .authorizedAlways
        #endif
    }
}