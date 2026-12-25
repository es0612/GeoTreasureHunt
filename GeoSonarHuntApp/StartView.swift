import SwiftUI
import GeoSonarCore

/// 起動画面。ここから地図選択と設定へ進む（#5）
struct StartView: View {
    let onStart: @MainActor () -> Void
    let onSettings: @MainActor () -> Void
    let onHowToPlay: @MainActor () -> Void

    var body: some View {
        // 大きな文字（AX5）では 1 画面に収まらないので、そのときだけスクロールさせる（#12）
        GeometryReader { proxy in
            ScrollView {
                content
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onSettings) {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("設定")
                .accessibilityIdentifier("settingsButton")
            }
        }
    }

    private var content: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)

            Image(systemName: "location.magnifyingglass")
                .font(.system(size: 72))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)

            Text("Geo Sonar Hunt")
                .font(.largeTitle)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text("公園にかくれた宝を、ダウジングとソナーで探そう")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            Button(action: onStart) {
                Text("宝探しを始める")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("startHuntButton")

            Button(action: onHowToPlay) {
                Label("遊び方", systemImage: "questionmark.circle")
                    .font(.body)
                    // 押せる広さを 44pt にする（文字だけだと約 20pt だった）
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("howToPlayButton")

            Text("バージョン \(GeoSonarCore.version)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

#Preview {
    NavigationStack {
        StartView(onStart: {}, onSettings: {}, onHowToPlay: {})
    }
}
