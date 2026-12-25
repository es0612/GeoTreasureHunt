import SwiftUI
import GeoSonarCore

/// 遊び方を 4 ページで見せる画面（#10）。
/// 「つぎへ」で進み、最後の「はじめる」か「とばす」で閉じる。どちらも完了として覚える
@available(iOS 17.0, macOS 14.0, *)
public struct TutorialView: View {
    @State private var viewModel: TutorialViewModel
    private let startFromBeginning: Bool
    private let onFinish: @MainActor () -> Void

    /// - Parameter startFromBeginning: 起動画面の「遊び方」から開いたときは true（前に最後まで見ていても 1 ページ目から）
    public init(
        viewModel: TutorialViewModel,
        startFromBeginning: Bool = false,
        onFinish: @escaping @MainActor () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.startFromBeginning = startFromBeginning
        self.onFinish = onFinish
    }

    public var body: some View {
        // 大きな文字（AX5）では 1 画面に収まらないので、そのときだけスクロールさせる
        GeometryReader { proxy in
            ScrollViewReader { scroller in
                ScrollView {
                    content
                        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
                // 大きな文字では、下の「つぎへ」まで送ったまま次のページが開き、「とばす」が画面の外に出ていた。
                // ページが変わったら一番上へ戻す（#10）
                .onChange(of: viewModel.currentStep) {
                    scroller.scrollTo(Self.topAnchor, anchor: .top)
                }
            }
        }
        .task {
            await viewModel.loadTutorialState()
            if startFromBeginning || viewModel.isCompletedStep {
                await viewModel.startFromBeginning()
            }
        }
        .accessibilityIdentifier("tutorialView")
    }

    private static let topAnchor = "tutorialTop"

    private var page: TutorialPage? {
        TutorialPage.page(for: viewModel.currentStep)
    }

    private var content: some View {
        VStack(spacing: 24) {
            HStack {
                Spacer()
                Button {
                    Task { await skip() }
                } label: {
                    // 押せる広さを 44pt にする（文字だけだと約 20pt だった）
                    Text("とばす")
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("tutorialSkipButton")
                .accessibilityHint("遊び方を閉じて、最初の画面に戻ります")
            }
            .id(Self.topAnchor)

            Spacer(minLength: 0)

            if let page {
                Image(systemName: page.systemImage)
                    .font(.system(size: 72))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)

                Text(page.title)
                    .font(.title)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("tutorialTitle")

                Text(page.message)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            pageIndicator

            if let page {
                Button {
                    Task { await advance() }
                } label: {
                    Text(page.actionTitle)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("tutorialNextButton")
            }
        }
        .padding()
    }

    private var pageIndicator: some View {
        let current = TutorialPage.pageNumber(for: viewModel.currentStep) ?? 1
        let total = TutorialPage.steps.count
        return HStack(spacing: 8) {
            ForEach(1...total, id: \.self) { number in
                Circle()
                    .fill(number == current ? Color.accentColor : Color.secondary.opacity(0.3))
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(total) ページ中 \(current) ページ目")
    }

    private func advance() async {
        if viewModel.currentStep == .practiceMode {
            await viewModel.completeTutorial()
            onFinish()
        } else {
            await viewModel.advanceToNextStep()
        }
    }

    private func skip() async {
        await viewModel.skipTutorial()
        onFinish()
    }
}
