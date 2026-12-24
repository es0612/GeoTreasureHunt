import SwiftUI
import MapKit
import GeoSonarCore

/// A view that provides the main exploration interface for treasure hunting
@available(iOS 17.0, macOS 14.0, *)
public struct ExplorationView: View {
    // MARK: - Properties
    
    @State private var viewModel: ExplorationViewModel
    @State private var showingTreasureDiscovery = false
    @State private var discoveredTreasure: Treasure?
    
    // MARK: - Initialization
    
    public init(viewModel: ExplorationViewModel) {
        self._viewModel = State(initialValue: viewModel)
    }
    
    // MARK: - Body
    
    public var body: some View {
        ZStack {
            // Background Map
            mapView
            
            // Main UI Overlay
            // 地図の上に重ねる札とボタンは、文字を XXXL までにする。
            // それより大きいと「発見済み」「宝を探す」が「…」で切れ、モードの切り替えが枠からはみ出した（#10）
            VStack {
                // Top Controls
                topControlsView
                
                Spacer()
                
                // Mode-specific Interface
                // 方位磁石とソナーのボタンは下の札の上に寄せ、地図の上半分（公園の中心）をあける（#12）
                modeInterfaceView
                
                // Bottom Controls
                bottomControlsView
            }
            .padding()
            // 下の札とボタンが、地図の左下の「マップ」のロゴと「法的情報」のリンクに重なっていた（#12）
            .padding(.bottom, 24)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .navigationTitle("宝探し")
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .navigationBarBackButtonHidden(false)
        .task {
            await viewModel.startLocationTracking()
        }
        .onDisappear {
            viewModel.stopLocationTracking()
        }
        .alert("宝を発見しました！", isPresented: $showingTreasureDiscovery) {
            Button("続ける") {
                discoveredTreasure = nil
            }
        } message: {
            if let treasure = discoveredTreasure {
                Text("\(treasure.name)を発見しました！\n+\(treasure.points)ポイント")
            }
        }
        .errorOverlay(
            error: Binding(
                get: { viewModel.currentError },
                set: { _ in Task { await viewModel.clearError() } }
            ),
            onRetry: {
                Task {
                    await viewModel.retryLastOperation()
                }
            }
        )
        .accessibilityLabel("探索画面")
    }
    
    // MARK: - Private Views
    
    private var mapView: some View {
        Map(coordinateRegion: .constant(Self.displayRegion(
            center: viewModel.treasureMap.region.center,
            latitudeDelta: viewModel.treasureMap.region.span.latitudeDelta,
            longitudeDelta: viewModel.treasureMap.region.span.longitudeDelta
        )), showsUserLocation: true)
        .ignoresSafeArea()
        .accessibilityLabel("宝の地図")
        .accessibilityHint("今いる場所と、探す範囲を表示します")
    }
    
    /// 地図の真ん中には方位磁石とソナーのボタンが重なり、公園の中心にいると現在地の点が隠れた（#12）。
    /// 表示を 1.5 倍に広げ、公園の縦の長さの半分だけ南へずらして、公園の中心を画面の上のほうに出す。
    /// 縦長の画面では MapKit が横幅に合わせて縦を広げるので、公園の北の端も画面に残る。
    /// iPhone 17 Pro で 0.25 ずらしたときは、公園の中心が上から 395pt（方位磁石の丸は 302〜518pt）だった。
    /// 0.5 では約 310pt になり、下に寄せた方位磁石（上の端が約 380pt）の上に出る見込み。
    nonisolated static let southShift = 0.5
    nonisolated static let spanScale = 1.5
    
    nonisolated static func displayRegion(
        center: CLLocationCoordinate2D,
        latitudeDelta: Double,
        longitudeDelta: Double
    ) -> MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: center.latitude - latitudeDelta * southShift,
                longitude: center.longitude
            ),
            span: MKCoordinateSpan(
                latitudeDelta: latitudeDelta * spanScale,
                longitudeDelta: longitudeDelta * spanScale
            )
        )
    }
    
    private var topControlsView: some View {
        HStack {
            // Score Display
            VStack(alignment: .leading, spacing: 4) {
                Text("スコア")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("\(viewModel.currentSession.totalPoints)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.ultraThinMaterial)
            )
            
            Spacer()
            
            // Mode Toggle
            ModeToggleView(currentMode: viewModel.currentMode) { mode in
                viewModel.switchMode(to: mode)
            }
        }
        .accessibilityElement(children: .contain)
    }
    
    private var modeInterfaceView: some View {
        Group {
            switch viewModel.currentMode {
            case .dowsing:
                dowsingInterface
            case .sonar:
                sonarInterface
            }
        }
    }
    
    private var dowsingInterface: some View {
        VStack(spacing: 20) {
            // Dowsing Compass
            DowsingCompassView(direction: viewModel.directionToTreasure, heading: viewModel.deviceHeading)
            
            // Distance Information
            if viewModel.distanceToTreasure > 0 {
                VStack(spacing: 4) {
                    Text("最寄りの宝まで")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("\(Int(viewModel.distanceToTreasure))m")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.ultraThinMaterial)
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("ダウジング")
    }
    
    private var sonarInterface: some View {
        VStack(spacing: 30) {
            // Sonar Button
            Button(action: {
                Task {
                    await viewModel.sendSonarPing()
                }
            }) {
                VStack(spacing: 8) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 40))
                    
                    // 「ソナーピング送信」は大きな文字で語の途中で折れたので、見える文字は短くする（#12）。
                    // 読み上げとテストは下の accessibilityLabel の「ソナーピング送信」のまま
                    Text("ソナーを\n送る")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.8)
                }
                .foregroundColor(.white)
                .frame(width: 160, height: 160)
                .background(
                    Circle()
                        .fill(.blue.gradient)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("ソナーピング送信")
            .accessibilityHint("ダブルタップで、宝までの近さを音と振動で知らせます")
            
            // Distance Information
            if viewModel.distanceToTreasure > 0 {
                VStack(spacing: 4) {
                    Text("最寄りの宝まで")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("\(Int(viewModel.distanceToTreasure))m")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.ultraThinMaterial)
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("ソナー")
    }
    
    private var bottomControlsView: some View {
        HStack {
            // Discovered Treasures Count
            VStack(alignment: .leading, spacing: 4) {
                Text("発見済み")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("\(viewModel.currentSession.discoveredTreasures.count)/\(viewModel.treasureMap.treasures.count)")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.ultraThinMaterial)
            )
            
            Spacer()
            
            // Check for Discovery Button
            Button("宝を探す") {
                Task {
                    if let treasure = await viewModel.checkForTreasureDiscovery() {
                        discoveredTreasure = treasure
                        showingTreasureDiscovery = true
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("宝を探す")
            .accessibilityHint("ダブルタップで、宝が見つかる近さにいるか調べます")
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Preview

@available(iOS 17.0, macOS 14.0, *)
#Preview {
    // Preview is simplified to avoid mock dependencies
    NavigationView {
        Text("ExplorationView Preview")
            .navigationTitle("宝探し")
    }
}