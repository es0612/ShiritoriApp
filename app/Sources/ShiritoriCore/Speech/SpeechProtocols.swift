/// 聞き取りが使えるかどうか。
public enum ListeningAvailability: Equatable, Sendable {
    case ready
    /// マイクか音声認識の許可が無い
    case denied
    /// この端末では、端末内の日本語認識が使えない
    case unsupported
    /// Siri と音声入力が両方オフで、端末内の認識が断られた（kLSRErrorDomain 201）。
    /// 許可を確かめる段階では分からず、最初の聞き取りで初めて分かる（#19 (c)）
    case dictationOff
    /// 日本語の認識モデルが端末に入っていない（kLSRErrorDomain 102）。音声入力をオンにすると入ることが多い（#19 (c)）
    case languageMissing
}

/// 端末の設定のせいで聞き取れなかったときに `listen` が投げる。
/// 子供に言い直しを続けさせず、親が直せる画面（`UnavailableView`）へ回すために、ほかの失敗と分ける（#19 (c)）
public struct ListeningSetupRequired: Error, Equatable, Sendable {
    public let availability: ListeningAvailability

    public init(_ availability: ListeningAvailability) {
        self.availability = availability
    }
}

/// 子供の声を聞いて、認識の候補を返す。
///
/// 画面の状態（ViewModel）はこのプロトコル越しに聞くので、テストでは即座に返る偽物に差し替えられる。
public protocol SpeechListening: Sendable {
    /// 許可を求め、端末内認識が使えるかを返す
    func prepare() async -> ListeningAvailability
    /// 聞き始め、話し終わりを検知したら認識の候補（第1候補が先頭）を返す。何も聞こえなければ空。
    /// 端末の設定のせいで聞き取れないときは `ListeningSetupRequired` を投げる
    func listen(hints: [String]) async throws -> [String]
}

/// アプリの声。
@MainActor
public protocol SpeechSpeaking: AnyObject {
    /// 言い終わるか `stop()` されるまで待つ
    func speak(_ text: String) async
    func stop()
}
