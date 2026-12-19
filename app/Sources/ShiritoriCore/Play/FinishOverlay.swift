import SwiftUI

/// おわりの表示。あそぶ画面の上に重ねる。
struct FinishOverlay: View {
    let viewModel: PlayViewModel
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 24) {
            // 「さいこう きろく！」は札にして、主役の回数とは大きさを分ける
            if viewModel.isNewRecord {
                Text(Phrases.newRecord)
                    .font(theme.font(22, .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(theme.accent))
                    .accessibilityLabel(Phrases.newRecord)
            }

            Text(Phrases.finished(viewModel.chainCount))
                .font(theme.font(40, .heavy))
                .multilineTextAlignment(.center)
                // 1 行に収める。折り返すと「つながっ／たね」と言葉の途中で切れるため、入らなければ縮める
                .lineLimit(1)
                .minimumScaleFactor(0.5)

            // この回につないだ言葉を全部並べる（何をつないだかを、親子でふり返れるように）
            // 長い回は、入りきらない分だけスクロールにする
            ViewThatFits(in: .vertical) {
                finishedChain
                ScrollView { finishedChain }
            }
            .frame(maxHeight: 240)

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
                // すりガラスだと色が抜けて地味になるので、案の背景色で覆う（標準の案はすりガラスのまま）
                // 少しでも透かすと、下のあそぶ画面の言葉がカードの後ろに薄く重なって見えるので、不透明にする
                if let background = theme.background {
                    background
                } else {
                    Rectangle().fill(.regularMaterial)
                }
                // 文字とボタンの後ろに置く。「動きを減らす」で止まった紙が文字に重ならないように
                if viewModel.isNewRecord {
                    ConfettiView()
                }
            }
            .ignoresSafeArea()
        }
    }
}

private extension FinishOverlay {
    var finishedChain: some View {
        ChainCardsView(words: viewModel.chain, size: 20, wraps: true)
            .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview {
    FinishOverlay(viewModel: .preview())
}
#endif
