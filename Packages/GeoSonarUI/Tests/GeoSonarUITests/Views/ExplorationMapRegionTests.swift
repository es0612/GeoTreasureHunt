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

    @Test("公園の縦の長さの 0.6 倍だけ南へずらす（公園の中心が画面の上のほうに出る）")
    func shiftsSouthBySixTenthsOfThePark() {
        #expect(abs((center.latitude - region.center.latitude) - latitudeDelta * 0.6) < 1e-12)
    }

    @Test("頼む範囲の中で、公園の中心は真ん中より上に来る")
    func parkCenterIsAboveMiddle() {
        let top = region.center.latitude + region.span.latitudeDelta / 2
        let fractionFromTop = (top - center.latitude) / region.span.latitudeDelta
        #expect(fractionFromTop < 0.3)
        #expect(fractionFromTop > 0)
    }

    @Test("東西は動かさず、縦横の比は変えない")
    func longitudeKeptAndAspectPreserved() {
        #expect(region.center.longitude == center.longitude)
        #expect(abs(region.span.longitudeDelta / region.span.latitudeDelta - longitudeDelta / latitudeDelta) < 1e-9)
    }

    /// 画面の寸法は 2026-12-26 のシミュレータ（iOS 26.5）の実測。xxxl は、この画面で出るいちばん大きい文字
    struct Screen: CustomTestStringConvertible, Sendable {
        let testDescription: String
        let width: Double
        let safeTop: Double
        let safeBottom: Double
        /// 上の札（スコア）の下端
        let cardBottom: Double
        /// 直径 220pt のときの方位磁石の丸の上端
        let fullCompassTop: Double
    }

    static let screens = [
        Screen(testDescription: "iPhone 17 標準", width: 402, safeTop: 116, safeBottom: 840, cardBottom: 192, fullCompassTop: 400),
        Screen(testDescription: "iPhone 17 xxxl", width: 402, safeTop: 116, safeBottom: 840, cardBottom: 207, fullCompassTop: 371),
        Screen(testDescription: "iPhone SE 標準", width: 375, safeTop: 74, safeBottom: 667, cardBottom: 151, fullCompassTop: 227),
        Screen(testDescription: "iPhone SE xxxl", width: 375, safeTop: 74, safeBottom: 667, cardBottom: 165, fullCompassTop: 198)
    ]

    @Test("公園の北の端は上の札より下、現在地の点は方位磁石より上に出る", arguments: screens)
    func parkFitsBetweenCardAndCompass(screen: Screen) {
        let parkHeight = screen.width / (ExplorationView.spanScale * cos(center.latitude * .pi / 180))
        let parkCenter = (screen.safeTop + screen.safeBottom) / 2 - ExplorationView.southShift * parkHeight
        let diameter = Double(ExplorationView.compassDiameter(availableHeight: screen.safeBottom - screen.safeTop))
        let compassTop = screen.fullCompassTop + 220 - diameter
        let dotRadius = 11.0

        #expect(parkCenter - parkHeight / 2 >= screen.cardBottom)
        #expect(parkCenter + dotRadius <= compassTop)
    }

    @Test("方位磁石は、高い画面では 220pt、低い画面では小さく、140pt より小さくしない")
    func compassDiameterFollowsHeight() {
        #expect(ExplorationView.compassDiameter(availableHeight: 724) == 220)
        #expect(ExplorationView.compassDiameter(availableHeight: 593) < 150)
        #expect(ExplorationView.compassDiameter(availableHeight: 300) == 140)
    }
}
