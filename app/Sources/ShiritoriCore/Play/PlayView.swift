import SwiftUI

/// あそぶ画面（設計書 §5.1）。M1 では見た目を作り込まず、文字とボタンだけ。
struct PlayView: View {
    /// あそぶ画面に並べる、手前の言葉の枚数（入りきらなければ減らす）
    private static let visibleHistory = 3
    let viewModel: PlayViewModel
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 20) {
            header
            chainRow
            Spacer(minLength: 0)
            appWord
            Text(Phrases.nextHead(viewModel.headLabel))
                .font(theme.font(28, .semibold))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Spacer(minLength: 0)
            micButton
            heardRow
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var header: some View {
        HStack {
            // 回数は数字を大きく。絵文字（⭐）は使わず、アプリの色の札にする
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(viewModel.chainCount)")
                    .font(theme.font(30, .heavy))
                Text("かい つながった")
                    .font(theme.font(18, .bold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(Capsule().fill(theme.accent))
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(viewModel.chainCount)かい つながった")
            Spacer()
            Button("おしまい") { viewModel.finishTapped() }
                .font(theme.font(20, .semibold))
                .buttonStyle(.bordered)
                .accessibilityLabel("おしまい")
        }
    }

    /// 言葉のつながり（いまの言葉の手前の 3 つ）をカードで並べる。つなぎの文字は同じ色の丸で結び、
    /// 字が読めない子でも「つながった」が目で分かるようにする。長い読みは 1 語ずつ縮める（#16-2）。
    /// 最後のカードのおしりの丸は、下に大きく出す今の言葉へ続く
    private var chainRow: some View {
        // 手前の言葉が 3 つ以下なら左端は最初の言葉。それより多いと、左端も画面の外の言葉とつながっている
        ChainCardsView(words: Array(viewModel.chain.dropLast().suffix(Self.visibleHistory)), size: 22, continues: true,
                       startsChain: viewModel.chain.count <= Self.visibleHistory + 1, limit: 6)
            .frame(minHeight: 48)
    }

    /// アプリの言葉。次に使う文字が分かるよう、最後の文字を強調する
    private var appWord: some View {
        let reading = viewModel.appWord?.reading ?? ""
        // あたまの字は、上のカードのおしりと同じオレンジの丸で囲み、つながりを続ける。
        // 次に使う字（末尾の「ー」は飛ばした字）はオレンジの文字にして、丸（つないだ字）と見分ける
        let parts = ChainCardText.split(reading, isFirst: viewModel.chain.count <= 1, isLast: false)
        let size: CGFloat = 64
        return HStack(spacing: 2) {
            if let head = parts.head {
                Text(head)
                    .foregroundStyle(.white)
                    .frame(minWidth: size * 1.3, minHeight: size * 1.3)
                    .background(Circle().fill(theme.accent))
            }
            Text(parts.body) + Text(parts.tail ?? "").foregroundStyle(theme.accent) + Text(parts.trailer)
        }
        .font(theme.font(size, .heavy))
        .minimumScaleFactor(0.3)
        .lineLimit(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(reading)
    }

    private var micButton: some View {
        Button {
            Task { await viewModel.micTapped() }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: viewModel.phase == .listening ? "waveform" : "mic.fill")
                    .font(.system(size: 64))
                Text(micCaption)
                    .font(theme.font(22, .bold))
            }
            .frame(maxWidth: 320, minHeight: 180)
            .modifier(TextColor(color: theme.onAccent))
        }
        .buttonStyle(.borderedProminent)
        .tint(viewModel.phase == .listening ? theme.listening : theme.accent)
        // 子供の番のときだけ押せる。アプリが話している間に押しても、自分の声を拾わないようにするため
        .disabled(viewModel.phase != .waitingForChild)
        .accessibilityLabel(micCaption)
    }

    private var micCaption: String {
        switch viewModel.phase {
        case .listening: "きいてるよ…"
        case .waitingForChild: "おして はなしてね"
        default: "ちょっと まってね"
        }
    }

    /// 聞き取った言葉と「ちがうよ」。聞き間違いを、子供にも横にいる親にも分かるようにする
    private var heardRow: some View {
        HStack(spacing: 12) {
            if let heard = viewModel.heardReading {
                Text("きこえた: 「\(heard)」")
                    .font(theme.font(20, .medium))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            } else if viewModel.lastVerdict == .unreadable {
                Text("きこえなかったよ")
                    .font(theme.font(20, .medium))
            }
            if viewModel.canUndo {
                Button("ちがうよ") { viewModel.undoTapped() }
                    .font(theme.font(20, .semibold))
                    .buttonStyle(.bordered)
                .accessibilityLabel("ちがうよ。いいなおす")
            }
        }
        .frame(minHeight: 48)
    }
}

#if DEBUG
#Preview {
    PlayView(viewModel: .preview())
}
#endif
