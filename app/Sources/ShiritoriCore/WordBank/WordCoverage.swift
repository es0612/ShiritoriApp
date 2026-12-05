/// 辞書が、どの文字からでも続けられるだけの言葉を持っているかを数える（設計書 §7）。
///
/// アプリの番で、子供の言葉の終わりの文字から始まる言葉が少ないと、同じ言葉ばかり出たり
/// 「ことばが なくなっちゃった」で早く終わったりする。そのため、最初の文字ごとに下限を置く
public enum WordCoverage {
    /// 下限を守る文字。清音・濁音・半濁音の 1 文字。
    /// 「ぢ・づ・を・ゐ・ゑ・ん」と小さい文字は、その文字で始まる子供向けの言葉がほとんど無いので入れない
    public static let requiredHeads: [String] = Array(
        "あいうえお" + "かきくけこ" + "さしすせそ" + "たちつてと" + "なにぬねの"
        + "はひふへほ" + "まみむめも" + "やゆよ" + "らりるれろ" + "わ"
        + "がぎぐげご" + "ざじずぜぞ" + "だでど" + "ばびぶべぼ" + "ぱぴぷぺぽ"
    ).map(String.init)

    /// 下限の例外（文字 → 理由）。子供が知っている言葉で 5 語に届かない文字だけを、理由を添えて置く
    public static let exemptions: [String: String] = [
        // 2026-12-05 オーナー承認の辞書（869 語）で 4 語。5 語目に、4〜8 歳が知っている名詞が見つからなかった
        "ぜ": "ぜりー・ぜろ・ぜんまい・ぜんざい の 4 語まで",
    ]

    /// 例外を除いて、下限に届かない文字と、その語数を返す
    public static func shortfalls(in words: [Word], minimum: Int) -> [String: Int] {
        var counts: [String: Int] = [:]
        for word in words {
            if let first = word.reading.first {
                counts[String(first), default: 0] += 1
            }
        }
        var result: [String: Int] = [:]
        for head in requiredHeads where exemptions[head] == nil {
            let count = counts[head] ?? 0
            if count < minimum {
                result[head] = count
            }
        }
        return result
    }
}
