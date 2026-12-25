import Testing
import GeoSonarCore
@testable import GeoSonarUI

/// 遊び方のページの中身（#10）
@Suite("TutorialPage")
struct TutorialPageTests {
    @Test("おわり以外の 4 つのステップに、順番どおりページがある")
    func everyStepButCompletedHasAPage() {
        #expect(TutorialPage.steps == [.welcome, .dowsingExplanation, .sonarExplanation, .practiceMode])
        for step in TutorialPage.steps {
            #expect(TutorialPage.page(for: step) != nil)
        }
        #expect(TutorialPage.page(for: .completed) == nil)
    }

    @Test("ページの番号は 1 から 4")
    func pageNumbers() {
        #expect(TutorialPage.pageNumber(for: .welcome) == 1)
        #expect(TutorialPage.pageNumber(for: .practiceMode) == 4)
        #expect(TutorialPage.pageNumber(for: .completed) == nil)
    }

    @Test("最後のページだけボタンが「はじめる」")
    func lastPageStarts() {
        let titles = TutorialPage.steps.compactMap { TutorialPage.page(for: $0)?.actionTitle }
        #expect(titles == ["つぎへ", "つぎへ", "つぎへ", "はじめる"])
    }

    @Test("文は日本語で、1 ページ 60 字以内")
    func textsAreShortJapanese() {
        for step in TutorialPage.steps {
            guard let page = TutorialPage.page(for: step) else { continue }
            #expect(!page.title.isEmpty)
            #expect(page.message.count <= 60, "\(step) の文が \(page.message.count) 字")
            let text = page.title + page.message
            #expect(!text.contains { $0.isASCII && $0.isLetter }, "\(step) に英字がある")
        }
    }

    @Test("ソナーのページは、画面のボタンと同じ「ソナーを送る」で説明する")
    func sonarPageMatchesButton() {
        #expect(TutorialPage.page(for: .sonarExplanation)?.message.contains("ソナーを送る") == true)
    }
}
