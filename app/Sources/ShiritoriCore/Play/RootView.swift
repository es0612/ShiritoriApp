import SwiftUI
#if os(iOS)
import UIKit
#endif

/// アプリの最初の画面。状態に合わせて、タイトル・あそぶ画面・あそべない画面を出し分ける。
public struct RootView: View {
    @State private var viewModel: PlayViewModel
    private let theme: Theme

    /// 本物の部品（同梱の辞書・端末内の音声認識・OS の読み上げ）で組み立てる
    public init() {
        #if DEBUG
        // Simulator で画面を撮るときだけ（起動引数 -scene）。ScreenshotScene を参照
        if let scene = ScreenshotScene.current {
            let themeName = UserDefaults.standard.string(forKey: "theme")
            self.init(viewModel: scene.makeViewModel(), theme: themeName.map(Theme.named) ?? .chosen)
            return
        }
        #endif
        let bank: WordBank
        do {
            bank = try WordBank.bundled()
        } catch {
            // 同梱の辞書が読めないのはビルドの不備。落とさず、空の辞書で「ことばが なくなっちゃった」に進ませる
            AppLog.play.error("辞書を読み込めない: \(String(describing: error), privacy: .public)")
            bank = WordBank(words: [])
        }
        #if os(iOS)
        let sound: any SoundPlaying = ToneSoundPlayer()
        #else
        let sound: any SoundPlaying = SilentSoundPlayer()
        #endif
        self.init(viewModel: PlayViewModel(bank: bank, listener: OnDeviceSpeechListener(), speaker: SystemSpeaker(), sound: sound, records: BestRecordStore(defaults: .standard)))
    }

    /// プレビューやテストで、偽物の部品を入れた状態を渡す
    public init(viewModel: PlayViewModel, theme: Theme = .chosen) {
        _viewModel = State(initialValue: viewModel)
        self.theme = theme
    }

    public var body: some View {
        screen
            .environment(\.theme, theme)
            .modifier(ThemeColors(tint: theme.buttonTint, text: theme.text))
            .background {
                if let background = theme.background {
                    background.ignoresSafeArea()
                }
            }
            .preferredColorScheme(theme.colorScheme)
            .modifier(ScreenAwake(isOn: viewModel.phase.keepsScreenAwake))
    }

    @ViewBuilder
    private var screen: some View {
        switch viewModel.phase {
        case .title:
            TitleView(viewModel: viewModel)
        case .unavailable(let availability):
            UnavailableView(viewModel: viewModel, availability: availability)
        case .appSpeaking, .waitingForChild, .listening, .finished:
            PlayView(viewModel: viewModel)
                .overlay {
                    if viewModel.phase == .finished {
                        FinishOverlay(viewModel: viewModel)
                    }
                }
        }
    }
}

#if DEBUG
#Preview("タイトル") {
    RootView(viewModel: .preview())
}
#endif

/// 案が決めているときだけ、画面全体のボタンの色と文字色を変える。
/// 標準の案で `.tint` や `.foregroundStyle` を付けると、枠だけのボタンの地の色が変わってしまうため
private struct ThemeColors: ViewModifier {
    let tint: Color?
    let text: Color?

    func body(content: Content) -> some View {
        content
            .tint(tint)
            .modifier(TextColor(color: text))
    }
}

/// あそんでいる間だけ、iPhone の自動ロックを止める（#49）。いつ止めるかは `Phase.keepsScreenAwake` が決める
private struct ScreenAwake: ViewModifier {
    let isOn: Bool

    func body(content: Content) -> some View {
        #if os(iOS)
        content
            .onChange(of: isOn, initial: true) { _, isOn in
                UIApplication.shared.isIdleTimerDisabled = isOn
            }
            .onDisappear {
                UIApplication.shared.isIdleTimerDisabled = false
            }
        #else
        content
        #endif
    }
}
