import GeoSonarCore

/// 遊び方の 1 ページに出す絵と文（#10）。
/// 文は画面から分けてここに置き、テストで中身を確かめる
public struct TutorialPage: Equatable, Sendable {
    public let systemImage: String
    public let title: String
    public let message: String
    /// 下のボタンの文字
    public let actionTitle: String

    /// 見せるページの順番（`.completed` はページを持たない）
    public static let steps: [TutorialStep] = TutorialStep.allCases.filter { $0 != .completed }

    public static func page(for step: TutorialStep) -> TutorialPage? {
        switch step {
        case .welcome:
            return TutorialPage(
                systemImage: "map.fill",
                title: "公園で 宝さがし",
                message: "公園のどこかに、宝がかくれています。スマホを持って歩きながら、近くの宝を探そう。",
                actionTitle: "つぎへ"
            )
        case .dowsingExplanation:
            return TutorialPage(
                systemImage: "location.north.line.fill",
                title: "ダウジングで 方角を知る",
                message: "針が、いちばん近い宝の方角を指します。スマホを回すと針も回るので、針の向きへ歩こう。",
                actionTitle: "つぎへ"
            )
        case .sonarExplanation:
            return TutorialPage(
                systemImage: "dot.radiowaves.left.and.right",
                title: "ソナーで 近さを知る",
                message: "「ソナーを送る」を押すと、宝に近いほど音と振動が強くなります。方角が分からないときに使おう。",
                actionTitle: "つぎへ"
            )
        case .practiceMode:
            return TutorialPage(
                systemImage: "star.fill",
                title: "近づいたら 宝を探す",
                message: "宝のすぐそばまで来たら「宝を探す」を押そう。見つけた宝の点数が、スコアに入ります。",
                actionTitle: "はじめる"
            )
        case .completed:
            return nil
        }
    }

    /// ページの番号（1 から）。`.completed` は nil
    public static func pageNumber(for step: TutorialStep) -> Int? {
        steps.firstIndex(of: step).map { $0 + 1 }
    }
}
