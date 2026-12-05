/// アプリが言う・見せる台詞（設計書 §5.3）。すべてひらがな。
///
/// 間違いを責める言い方はしない。言い直しを促すだけにする。
public enum Phrases {
    /// アプリの言葉は、読みをそのまま言う
    public static func appWord(_ reading: String) -> String { reading }
    public static func nextHead(_ head: String) -> String { "つぎは 「\(head)」 から！" }
    public static let askAgain = "もういちど いってね"
    /// 聞き取りそのものが始められなかったとき（通話中など）。子供のせいではないので、言い方を分ける
    public static let cannotListen = "いまは きけないみたい。もういちど おしてね"
    public static func wrongHead(_ head: String) -> String { "「\(head)」から だよ" }
    public static let endsWithN = "「ん」が ついちゃった！ もういっかい"
    public static let alreadyUsed = "それ もう いったよ"
    /// 正しかったとき。聞き取った言葉を言い返してから、アプリの言葉に続ける（回数は画面に出ている）
    public static func accepted(_ reading: String) -> String { "\(reading)！" }
    /// 正しかったのに読みが無いときの予備（起きない経路）。空文字を話して待たせないよう、M1 の言い方に戻す
    public static func countedUp(_ count: Int) -> String { "\(count)かいめ！" }
    /// 言い直しのとき。聞き取った言葉を問いかけで言い返し、聞き違いなら「ちがうよ」を押すきっかけにする
    public static func echoed(_ reading: String, _ reaction: String) -> String { "\(reading)？ \(reaction)" }
    public static let giveUp = "まいった！"
    public static let outOfWords = "ことばが なくなっちゃった！"
    public static func finished(_ count: Int) -> String { "\(count)かい つながったね！" }
    /// タイトルに出す最高記録（設計書 §5.1）
    public static func best(_ count: Int) -> String { "さいこう \(count)かい" }
    /// おわりで最高記録を更新したとき
    public static let newRecord = "さいこう きろく！"

    /// 言い返しと表示に使う読みの長さの上限。後ろの話し声などが混ざると、とても長い読みになるため（#16）
    public static let readingLimit = 8
    /// 上限を超えた読みは、先頭だけ残して「…」を付ける
    public static func shortened(_ reading: String, limit: Int = readingLimit) -> String {
        reading.count > limit ? String(reading.prefix(limit)) + "…" : reading
    }
    /// つながりの表示。長い読みが 1 つあっても、ほかの言葉まで小さくならないよう 1 語ずつ縮める
    public static func chainDisplay(_ chain: [String]) -> String {
        chain.map { shortened($0) }.joined(separator: " → ")
    }
    /// つながりの読み上げ（VoiceOver）。アプリの言葉と続けて読まれるので、前置きで区切る。
    /// 長い読みは表示と同じ長さで切る。「…」は「てんてんてん」と読まれやすいので付けない
    public static func chainAccessibility(_ chain: [String]) -> String {
        "これまでの ことば、" + chain.map { String($0.prefix(readingLimit)) }.joined(separator: "、")
    }
}
