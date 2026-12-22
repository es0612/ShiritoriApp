import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// マイクや音声認識が使えないときの画面。文字入力の代わりは v1 では用意しない。
struct UnavailableView: View {
    let viewModel: PlayViewModel
    @Environment(\.theme) private var theme
    let availability: ListeningAvailability

    var body: some View {
        VStack(spacing: 28) {
            Text(message)
                .font(theme.font(26, .bold))
                .multilineTextAlignment(.center)

            if availability != .unsupported {
                // 設定アプリのこのアプリの画面へ。Siri や音声入力の画面は開けないので、許可の無いときだけ出す
                #if canImport(UIKit)
                if availability == .denied {
                    Button { openSettings() } label: {
                        Text("せっていを ひらく")
                            .font(theme.font(24, .bold))
                            .modifier(TextColor(color: theme.onAccent))
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("せっていを ひらく")
                }
                #endif

                // 設定で許可してアプリに戻ったあと、ここからやり直せる
                Button("もういちど ためす") {
                    Task { await viewModel.startTapped() }
                }
                .font(theme.font(22, .semibold))
                .buttonStyle(.bordered)
                .accessibilityLabel("もういちど ためす")
            }

            Button("もどる") { viewModel.backToTitleTapped() }
                .font(theme.font(20, .semibold))
                .accessibilityLabel("もどる")
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var message: String {
        switch availability {
        case .denied: "せっていで マイクと おんせいにんしきを ゆるしてね"
        case .unsupported: "この たんまつでは あそべません"
        // 親が読む文。Siri と音声入力は、どちらか一方をオンにすれば聞けるという報告に合わせている（#19）
        case .dictationOff: "せっていの「Siri」か、「キーボード」の「おんせいにゅうりょく」を オンにしてね"
        case .languageMissing: "せっていの「キーボード」で にほんごの「おんせいにゅうりょく」を オンにして、すこし まってから ためしてね"
        case .ready: ""
        }
    }

    #if canImport(UIKit)
    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
    #endif
}

#if DEBUG
#Preview("きょか なし") {
    UnavailableView(viewModel: .preview(), availability: .denied)
}

#Preview("ひたいおう") {
    UnavailableView(viewModel: .preview(), availability: .unsupported)
}

#Preview("Siri オフ") {
    UnavailableView(viewModel: .preview(), availability: .dictationOff)
}

#Preview("モデル なし") {
    UnavailableView(viewModel: .preview(), availability: .languageMissing)
}
#endif
