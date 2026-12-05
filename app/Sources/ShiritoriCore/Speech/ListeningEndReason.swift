/// 聞き取りが終わった理由。記録に残して、後から「言いかけで切れていないか」（#11 の H2）を数える。
///
/// 「誰が録音を止めたか（理由）」と「そのあと認識器から何が来たか（終わり方）」を別の項目にして、
/// `理由=話し終わり 終わり方=打ち切り` のように出す。以前は「最長→最終結果待ちの打ち切り」のように「→」でつないでいたが、
/// 「最長」で前方一致させると両方が混ざって数えにくかった（#16-4）。項目を分ければ完全一致で数えられる。
public struct ListeningEndReason: Sendable {
    /// 誰が録音を止めたか
    private enum Stopper: String, Sendable {
        /// 話し終わりの判定が止める前に、認識器の側で終わった（または打ち切られた）
        case none = "なし"
        case silence = "話し終わり"
        case maximum = "最長"
    }

    /// 録音を止めたあと、認識器から何が来たか
    private enum Ending: Sendable {
        /// 何も来ないまま、流れが打ち切られた（「おしまい」など）
        case interrupted
        case final
        case error(ListeningFailure)
        /// 録音を止めたのに最終結果が来ず、途中結果のまま返した
        case timedOut
    }

    private var stopper = Stopper.none
    private var ending = Ending.interrupted

    public init() {}

    /// 認識器の最終結果を受け取ったか（受け取れずに途中結果で返したなら false）
    public var gotFinal: Bool {
        if case .final = ending { return true }
        return false
    }

    /// 記録に出す形。エラーのときだけ末尾に `エラー=<ドメイン>/<コード>` を足す
    public var text: String {
        let fields = "理由=\(stopper.rawValue) 終わり方="
        switch ending {
        case .interrupted: return fields + "中断"
        case .final: return fields + "最終結果"
        case .error(let failure): return fields + "エラー エラー=\(failure.text)"
        case .timedOut: return fields + "打ち切り"
        }
    }

    public mutating func detectorFinished(_ reason: EndOfSpeechDetector.FinishReason) {
        stopper = reason == .silence ? .silence : .maximum
    }

    public mutating func finalArrived() {
        ending = .final
    }

    public mutating func failed(_ failure: ListeningFailure) {
        ending = .error(failure)
    }

    /// 録音を止めたのに最終結果が来なかったとき。録音を止めるのは話し終わりの判定なので、
    /// `detectorFinished` の後でしか呼ばれない（今の呼び出し順。#16-6）。前に呼ぶと「理由=なし 終わり方=打ち切り」という
    /// 起こりえない組み合わせになり、H2 の数を狂わせるので、開発中に気づけるよう assert で止める
    public mutating func timedOut() {
        assert(stopper != .none, "timedOut() は detectorFinished(_:) の後に呼ぶ")
        ending = .timedOut
    }
}
