import Testing
@testable import ShiritoriCore

/// 判定（設計書 §5.3）。上から順に当てはめる。
@Suite struct ShiritoriRulesJudgeTests {
    let heads = ["ご"]
    let used: Set<String> = ["ごま"]

    private func judge(_ reading: String?) -> Verdict {
        ShiritoriRules.judge(reading: reading, heads: heads, used: used)
    }

    @Test func unreadable_whenNoReading() {
        #expect(judge(nil) == .unreadable)
        #expect(judge("") == .unreadable)
        #expect(judge("ごりら1") == .unreadable)
    }

    @Test func unreadable_whenNextHeadCannotBeDecided() {
        #expect(judge("ー") == .unreadable)
    }

    /// 考え中の「うー」が「うううう」と聞き取られて、言葉として通った（#24。2026-12-05 のログ）
    @Test func unreadable_whenOnlyFillerVoice() {
        #expect(judge("ごごご") == .unreadable)
        #expect(ShiritoriRules.judge(reading: "うううう", heads: ["う"], used: []) == .unreadable)
    }

    /// 同じ文字だけの読みは、つなぎ声とみなす。3 文字以上、または母音の 2 文字。
    /// 「もも」「ぱぱ」のような 2 文字の言葉は弾かない（辞書にない言葉も受け入れる、設計書 §5.3）
    @Test(arguments: [
        ("うううう", true), ("ううう", true), ("うう", true), ("ああ", true), ("ままま", true), ("うううー", true), ("うーうー", true),
        ("もも", false), ("ぱぱ", false), ("ここ", false), ("う", false), ("うさぎ", false), ("うー", false),
    ])
    func isFiller(reading: String, expected: Bool) {
        #expect(ShiritoriRules.isFiller(reading) == expected)
    }

    @Test func wrongHead_reportsTheHeadToUse() {
        #expect(judge("らっぱ") == .wrongHead(expected: "ご"))
    }

    @Test func endsWithN() {
        #expect(judge("ごはん") == .endsWithN)
    }

    @Test func endsWithN_evenWhenStretched() {
        // 「ごはんー」と伸ばして言っても「ん」で終わる言葉として扱う
        #expect(judge("ごはんー") == .endsWithN)
    }

    @Test func alreadyUsed() {
        #expect(judge("ごま") == .alreadyUsed)
    }

    @Test func accepted_evenIfNotInAnyDictionary() {
        #expect(judge("ごりら") == .accepted)
        #expect(judge("ごにょごにょ") == .accepted)
    }

    @Test func accepted_singleCharacterWord() {
        #expect(judge("ご") == .accepted)
    }

    @Test func wrongHead_isCheckedBeforeEndsWithN() {
        #expect(judge("ぱんつくったん") == .wrongHead(expected: "ご"))
    }
}
