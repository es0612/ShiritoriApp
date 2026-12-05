import SwiftUI

/// あそぶ画面（設計書 §5.1）。M1 では見た目を作り込まず、文字とボタンだけ。
struct PlayView: View {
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
            Text("⭐ \(viewModel.chainCount)かい つながった")
                .font(theme.font(22, .bold))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .accessibilityLabel("\(viewModel.chainCount)かい つながった")
            Spacer()
            Button("おしまい") { viewModel.finishTapped() }
                .font(theme.font(20, .semibold))
                .buttonStyle(.bordered)
                .accessibilityLabel("おしまい")
        }
    }

    /// 言葉のつながり（直近 3 つ）。子供の言葉を受けてアプリが続けたことを、親子が目で追えるようにする。
    /// 長い読みは 1 語ずつ縮める（#16-2）。空のときは VoiceOver で空の要素にならないよう隠す（#16-3）
    private var chainRow: some View {
        Text(Phrases.chainDisplay(viewModel.recentChain))
            .font(theme.font(22, .semibold))
            .foregroundStyle(theme.subText)
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .accessibilityLabel(Phrases.chainAccessibility(viewModel.recentChain))
            .accessibilityHidden(viewModel.recentChain.isEmpty)
    }

    /// アプリの言葉。次に使う文字が分かるよう、最後の文字を強調する
    private var appWord: some View {
        let reading = viewModel.appWord?.reading ?? ""
        return (Text(String(reading.dropLast())) + Text(String(reading.suffix(1))).foregroundStyle(.tint))
            .font(theme.font(64, .heavy))
            .minimumScaleFactor(0.3)
            .lineLimit(1)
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
