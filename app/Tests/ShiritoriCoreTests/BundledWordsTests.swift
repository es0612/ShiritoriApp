import Testing
@testable import ShiritoriCore

/// アプリに同梱する辞書が守るべき条件（設計書 §7）
@Suite struct BundledWordsTests {
    @Test func bundledWords_followTheRules() throws {
        let words = try WordBank.bundled().words
        #expect(words.count >= 240)
        #expect(Set(words.map(\.reading)).count == words.count, "重複がある")
        #expect(words.allSatisfy { Kana.isHiraganaWord($0.reading) }, "ひらがな以外が混ざっている")
        #expect(words.allSatisfy { !ShiritoriRules.endsWithN($0.reading) }, "「ん」で終わる語がある")
        #expect(words.allSatisfy { $0.reading.count >= 2 }, "1文字の語がある")
        #expect(!words.contains { $0.reading == "びーる" }, "子供向けでない語がある")
    }

    @Test func bundledWords_canAlwaysContinueFromTheirOwnEnding() throws {
        // アプリが出した言葉の次の文字を決められないと、あそびが止まる
        let words = try WordBank.bundled().words
        #expect(words.allSatisfy { !ShiritoriRules.nextHeads(after: $0.reading).isEmpty })
    }

    // MARK: - M2 の大きさ（設計書 §7: 800 語以上、最初の文字ごとに 5 語以上）

    @Test func bundledWords_reachM2Size() throws {
        #expect(try WordBank.bundled().words.count >= 800)
    }

    @Test func bundledWords_haveFivePerHead() throws {
        let shortfalls = WordCoverage.shortfalls(in: try WordBank.bundled().words, minimum: 5)
        #expect(shortfalls.isEmpty, "5 語に届かない文字: \(shortfalls.sorted { $0.key < $1.key })")
    }
}

/// 最初の文字ごとの語数を数える部品（辞書の中身に依らない）
@Suite struct WordCoverageTests {
    @Test func shortfalls_reportsHeadsBelowMinimum() {
        let words = ["あいす", "あお"].map { Word(reading: $0) }
        let shortfalls = WordCoverage.shortfalls(in: words, minimum: 5)
        #expect(shortfalls["あ"] == 2)
        #expect(shortfalls["か"] == 0, "1 語も無い文字は 0 として出す")
        #expect(WordCoverage.exemptions.keys.allSatisfy { shortfalls[$0] == nil }, "例外の文字は出さない")
    }

    @Test func requiredHeads_excludesUnreasonable() {
        let heads = Set(WordCoverage.requiredHeads)
        for excluded in ["ぢ", "づ", "を", "ん", "ゃ", "っ", "ぁ"] {
            #expect(!heads.contains(excluded), "\(excluded) は対象外")
        }
        for included in ["あ", "ぱ", "ぜ", "ご", "わ"] {
            #expect(heads.contains(included), "\(included) は対象")
        }
    }
}
