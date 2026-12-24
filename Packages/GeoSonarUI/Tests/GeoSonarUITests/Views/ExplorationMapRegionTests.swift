import Testing
import MapKit
@testable import GeoSonarUI

/// 地図の真ん中の方位磁石で現在地の点が隠れないように、表示をずらす計算（#12）
@Suite("ExplorationView display region")
struct ExplorationMapRegionTests {
    private let center = CLLocationCoordinate2D(latitude: 35.7148, longitude: 139.7745)
    private let latitudeDelta = 0.008
    private let longitudeDelta = 0.01

    private var region: MKCoordinateRegion {
        ExplorationView.displayRegion(center: center, latitudeDelta: latitudeDelta, longitudeDelta: longitudeDelta)
    }

    /// 画面の上からの割合（0 = 上の端、1 = 下の端）
    private func screenFraction(ofLatitude latitude: Double) -> Double {
        let top = region.center.latitude + region.span.latitudeDelta / 2
        return (top - latitude) / region.span.latitudeDelta
    }

    @Test("公園の中心は画面の上から 1/3 に来る（真ん中の方位磁石と重ならない）")
    func parkCenterSitsInUpperThird() {
        #expect(abs(screenFraction(ofLatitude: center.latitude) - 1.0 / 3.0) < 1e-9)
    }

    @Test("公園の北の端と南の端が両方とも画面に入る")
    func wholeParkStaysOnScreen() {
        let north = screenFraction(ofLatitude: center.latitude + latitudeDelta / 2)
        let south = screenFraction(ofLatitude: center.latitude - latitudeDelta / 2)
        #expect(north >= 0)
        #expect(south <= 1)
        #expect(abs(north - 0) < 1e-9)
        #expect(abs(south - 5.0 / 6.0) < 1e-9)
    }

    @Test("東西は動かさず、縦横の比は変えない")
    func longitudeKeptAndAspectPreserved() {
        #expect(region.center.longitude == center.longitude)
        #expect(abs(region.span.longitudeDelta / region.span.latitudeDelta - longitudeDelta / latitudeDelta) < 1e-9)
    }
}
