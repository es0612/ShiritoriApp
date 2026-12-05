import SwiftUI

/// おわりの表示。あそぶ画面の上に重ねる。
struct FinishOverlay: View {
    let viewModel: PlayViewModel
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 28) {
            if viewModel.isNewRecord {
                Text(Phrases.newRecord)
                    .font(theme.font(32, .heavy))
                    .accessibilityLabel(Phrases.newRecord)
            }

            Text(Phrases.finished(viewModel.chainCount))
                .font(theme.font(36, .heavy))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)

            Button {
                Task { await viewModel.startTapped() }
            } label: {
                Text("もういっかい")
                    .font(theme.font(28, .bold))
                    .frame(maxWidth: 280, minHeight: 72)
                    .modifier(TextColor(color: theme.onAccent))
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("もういっかい")

            Button("おわる") { viewModel.backToTitleTapped() }
                .font(theme.font(22, .semibold))
                .buttonStyle(.bordered)
                .accessibilityLabel("おわる")

            // TestFlight での確認用（設計書 §9 の物差し）。公開前（M3）に外す
            Text("ちがうよ \(viewModel.stats.corrections) / きこえなかった \(viewModel.stats.unheard) / いいなおし \(viewModel.stats.retries) / きけなかった \(viewModel.listenFailures)")
                .font(.footnote)
                .foregroundStyle(theme.subText)
                .multilineTextAlignment(.center)
                .accessibilityLabel("ちがうよ \(viewModel.stats.corrections)かい、きこえなかった \(viewModel.stats.unheard)かい、いいなおし \(viewModel.stats.retries)かい、きけなかった \(viewModel.listenFailures)かい")
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            ZStack {
                Rectangle().fill(.regularMaterial)
                // 文字とボタンの後ろに置く。「動きを減らす」で止まった紙が文字に重ならないように
                if viewModel.isNewRecord {
                    ConfettiView()
                }
            }
            .ignoresSafeArea()
        }
    }
}

#if DEBUG
#Preview {
    FinishOverlay(viewModel: .preview())
}
#endif
