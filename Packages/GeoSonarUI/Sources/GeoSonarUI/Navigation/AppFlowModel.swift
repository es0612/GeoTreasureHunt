import Foundation
import Observation
import GeoSonarCore

/// 探索画面へ渡す、選んだ地図とそのセッション
public struct ExplorationTarget: Hashable, Sendable {
    public let map: TreasureMap
    public let session: GameSession

    public init(map: TreasureMap, session: GameSession) {
        self.map = map
        self.session = session
    }

    // TreasureMap と GameSession は Hashable ではないので、id で見分ける
    public static func == (lhs: ExplorationTarget, rhs: ExplorationTarget) -> Bool {
        lhs.map.id == rhs.map.id && lhs.session.id == rhs.session.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(map.id)
        hasher.combine(session.id)
    }
}

/// 起動画面から先の行き先
public enum AppRoute: Hashable, Sendable {
    case mapSelection
    case exploration(ExplorationTarget)
}

/// 起動画面 → 地図選択 → 探索、と設定の開け閉めを持つ。
/// NavigationStack の path をここで持ち、画面はこの値を描くだけにする（#5）
@available(iOS 17.0, macOS 14.0, *)
@Observable
@MainActor
public final class AppFlowModel {
    public var path: [AppRoute] = []
    public var isShowingSettings = false
    /// 遊び方（チュートリアル）を全画面で出しているか（#10）
    public var isShowingTutorial = false

    public init() {}

    /// 起動画面の「宝探しを始める」
    public func startHunt() {
        path = [.mapSelection]
    }

    /// 地図を選んだら探索へ。地図選択の上には探索を 1 枚だけ積む
    public func beginExploration(map: TreasureMap, session: GameSession) {
        let target = AppRoute.exploration(ExplorationTarget(map: map, session: session))
        if let index = path.firstIndex(of: .mapSelection) {
            path = Array(path[...index]) + [target]
        } else {
            path = [.mapSelection, target]
        }
    }

    public func showSettings() {
        isShowingSettings = true
    }

    /// 初めて起動したときと、起動画面の「遊び方」から開く
    public func showTutorial() {
        isShowingSettings = false
        isShowingTutorial = true
    }

    /// 最後まで見た・とばしたときは、起動画面に戻る
    public func finishTutorial() {
        isShowingTutorial = false
    }

    public func returnToStart() {
        path = []
    }
}
