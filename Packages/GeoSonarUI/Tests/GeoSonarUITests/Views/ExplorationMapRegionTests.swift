import Testing
import MapKit
@testable import GeoSonarUI

/// 地図の真ん中の方位磁石で現在地の点が隠れないように、表示をずらす計算（#12）。
/// 画面の上で実際にどこに出るかは MapKit が画面の縦横比で決めるので、ここでは頼む範囲だけを見る。
/// 実際の位置はシミュレータで撮って確かめる。
@Suite("ExplorationView display region")
struct ExplorationMapRegionTests {
    private let center = CLLocationCoordinate2D(latitude: 35.7148, longitude: 139.7745)
    private let latitudeDelta = 0.008
    private let longitudeDelta = 0.01

    private var region: MKCoordinateRegion {
        ExplorationView.displayRegion(center: center, latitudeDelta: latitudeDelta, longitudeDelta: longitudeDelta)
    }

    @Test("公園の縦の長さの半分だけ南へずらす（公園の中心が画面の上のほうに出る）")
    func shiftsSouthByHalfThePark() {
        #expect(abs((center.latitude - region.center.latitude) - latitudeDelta * 0.5) < 1e-12)
    }

    @Test("頼む範囲の中で、公園の中心は真ん中より上に来る")
    func parkCenterIsAboveMiddle() {
        let top = region.center.latitude + region.span.latitudeDelta / 2
        let fractionFromTop = (top - center.latitude) / region.span.latitudeDelta
        #expect(fractionFromTop < 0.25)
        #expect(fractionFromTop > 0)
    }

    @Test("東西は動かさず、縦横の比は変えない")
    func longitudeKeptAndAspectPreserved() {
        #expect(region.center.longitude == center.longitude)
        #expect(abs(region.span.longitudeDelta / region.span.latitudeDelta - longitudeDelta / latitudeDelta) < 1e-9)
    }
}
