import Foundation

/// 聞き取りが認識器のエラーで終わったときの、エラーの種類。
///
/// 「何も聞こえなかった」（kAFAssistantErrorDomain 1110）と、子供が話したかどうかと関係のないエラー
/// （Siri・音声入力がオフ、言語モデルが無い など）は、どちらも空の候補として返り「きこえなかった」に数えられる。
/// 実際にどのエラーが来ているかを記録で確かめてから分け方を決めるため、まずドメインとコードだけを残す（#19 (a)）。
public struct ListeningFailure: Sendable, Equatable {
    public let domain: String
    public let code: Int

    public init(domain: String, code: Int) {
        self.domain = domain
        self.code = code
    }

    /// Swift の独自エラーも `NSError` に橋渡しされるので、どんなエラーでもドメインとコードが取れる
    public init(_ error: any Error) {
        let nsError = error as NSError
        self.init(domain: nsError.domain, code: nsError.code)
    }

    /// 記録に出す形。例: `kAFAssistantErrorDomain/1110`
    public var text: String { "\(domain)/\(code)" }

    /// 端末の設定のせいで認識できなかったときの、親に見せる画面の種類。そうでなければ nil。
    ///
    /// 分けるのは Apple のエラー表で設定の問題と分かる 2 つだけ（201: Siri・音声入力がオフ、102: モデルが無い）。
    /// 「何も聞こえなかった」（1110）やほかのエラーは、今までどおり空の候補として「きこえなかった」に数える。
    /// それらまで分けるか（#19 (b)）はオーナーが決めていない
    public var setupProblem: ListeningAvailability? {
        guard domain == "kLSRErrorDomain" else { return nil }
        switch code {
        case 201: return .dictationOff
        case 102: return .languageMissing
        default: return nil
        }
    }
}
