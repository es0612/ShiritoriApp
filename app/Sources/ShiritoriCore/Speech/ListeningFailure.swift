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
}
