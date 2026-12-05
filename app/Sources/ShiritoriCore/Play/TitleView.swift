import SwiftUI

/// タイトル。ボタンは「はじめる」1つだけ（登録や設定を挟まず、すぐ遊べるように）。
struct TitleView: View {
    let viewModel: PlayViewModel
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 48) {
            Text("おんせい しりとり")
                .font(theme.font(44, .heavy))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)

            // 0 回の記録は出さない（まだ遊んでいないのと同じ）
            if viewModel.bestRecord > 0 {
                Text(Phrases.best(viewModel.bestRecord))
                    .font(theme.font(28, .bold))
                    .accessibilityLabel(Phrases.best(viewModel.bestRecord))
            }

            Button {
                Task { await viewModel.startTapped() }
            } label: {
                Text("はじめる")
                    .font(theme.font(36, .bold))
                    .frame(maxWidth: 320, minHeight: 96)
                    .modifier(TextColor(color: theme.onAccent))
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("はじめる")
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if DEBUG
#Preview {
    TitleView(viewModel: .preview())
}
#endif
