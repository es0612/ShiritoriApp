import Testing
@testable import ShiritoriCore

/// 音声認識の結果（漢字・カタカナまじり）から読みを取る
@Suite struct ReadingExtractorTests {
    /// 入力は、聞き比べ試作（ビルド 43）で実機の音声認識が実際に返した文字列
    @Test(arguments: [
        ("りんご", "りんご"), ("ゴリラ", "ごりら"), ("ラッパ", "らっぱ"), ("パンダ", "ぱんだ"),
        ("牛乳", "ぎゅうにゅう"), ("うさぎ", "うさぎ"), ("キリン", "きりん"), ("車", "くるま"),
        ("ケーキ", "けーき"), ("新幹線", "しんかんせん"), ("猫", "ねこ"), ("おにぎり", "おにぎり"),
        ("りんご。", "りんご"),
    ])
    func reading(text: String, expected: String) {
        #expect(ReadingExtractor.reading(of: text) == expected)
    }

    /// OS の読みが、子供の言う読みと違う言葉（レビューで実際に変換して見つけたもの）
    @Test(arguments: [
        ("宝物", "たからもの"), ("腕時計", "うでどけい"),          // どちらも辞書にある言葉
        ("日曜日", "にちようび"), ("誕生日", "たんじょうび"), ("明日", "あした"), ("三日月", "みかづき"),
        ("お母さん", "おかあさん"), ("お父さん", "おとうさん"),
    ])
    func reading_usesChildFriendlyReading(text: String, expected: String) {
        #expect(ReadingExtractor.reading(of: text) == expected)
    }

    /// 文末の「だよ」などを落とす。「チキンだよ」を「ちきんだよ」として採り、「よ」から続けてしまった（#24）。
    /// 「だ」1 文字は落とさない（「らくだ」「からだ」は言葉の一部）
    @Test(arguments: [
        ("チキンだよ", "ちきん"), ("りんごです", "りんご"), ("ゴリラだね", "ごりら"), ("ライオンだよね", "らいおん"),
        ("猫だよ", "ねこ"), ("らくだ", "らくだ"), ("からだ", "からだ"), ("です", "です"),
        // 伸ばして言っても落とす（レビューの指摘）
        ("チキンだよー", "ちきん"), ("ゴリラだねー", "ごりら"),
        // 落とすと 1 文字しか残らないものは、言葉の一部とみなして落とさない（火種・子種。レビューの指摘）
        ("ひだね", "ひだね"), ("こだね", "こだね"),
        // 漢字の読みを上書きしたあとにも落とす
        ("宝物だよ", "たからもの"),
    ])
    func reading_dropsSentenceEnding(text: String, expected: String) {
        #expect(ReadingExtractor.reading(of: text) == expected)
    }

    @Test func reading_keepsLongVowelMarkInKanaPartOfMixedWord() {
        // かなの部分はそのまま使う（ローマ字経由にすると「ー」が母音に化ける）
        #expect(ReadingExtractor.reading(of: "コーヒー牛乳") == "こーひーぎゅうにゅう")
    }

    @Test func reading_returnsNilForUnreadable() {
        #expect(ReadingExtractor.reading(of: "") == nil)
        #expect(ReadingExtractor.reading(of: "ABC") == nil)
        #expect(ReadingExtractor.reading(of: "123") == nil)
        #expect(ReadingExtractor.reading(of: "。") == nil)
    }

    @Test func best_prefersCandidateMatchingHead() {
        let result = ReadingExtractor.best(from: ["車", "ごま"], heads: ["ご"])
        #expect(result?.reading == "ごま")
        #expect(result?.heard == "ごま")
    }

    @Test func best_fallsBackToFirstReadable() {
        let result = ReadingExtractor.best(from: ["ABC", "車"], heads: ["ご"])
        #expect(result?.reading == "くるま")
        #expect(result?.heard == "車")
    }

    @Test func best_returnsNilWhenNothingReadable() {
        #expect(ReadingExtractor.best(from: [], heads: ["ご"]) == nil)
        #expect(ReadingExtractor.best(from: ["ABC"], heads: ["ご"]) == nil)
    }

    // 何番目の候補を採ったか（#11 の H1: ヒントに引っぱられて第1候補以外を採っていないか、を数える）

    /// 2026-12-05 のログの候補そのまま（#24）
    @Test func best_skipsFillerCandidates() {
        #expect(ReadingExtractor.best(from: ["うううう", "ううう", "うう"], heads: ["う"]) == nil)
        let best = ReadingExtractor.best(from: ["うううう", "うさぎ"], heads: ["う"])
        #expect(best?.reading == "うさぎ")
        // 飛ばしても順位は元の位置のまま（#11 の H1 の数え方を変えない）
        #expect(best?.rank == 2)
    }

    @Test func best_dropsSentenceEndingOfFirstCandidate() {
        let best = ReadingExtractor.best(from: ["チキンだよ", "チキンだ", "チキン"], heads: ["ち"])
        #expect(best?.reading == "ちきん")
        #expect(best?.rank == 1)
    }

    @Test func best_rank_firstCandidate_is1() {
        #expect(ReadingExtractor.best(from: ["ごま", "車"], heads: ["ご"])?.rank == 1)
    }

    @Test func best_rank_secondCandidateMatchingHead_is2() {
        #expect(ReadingExtractor.best(from: ["車", "ごま"], heads: ["ご"])?.rank == 2)
    }

    @Test func best_rank_fallbackSkipsUnreadable() {
        // 当てはまる候補が無く、読めない第1候補を飛ばした
        #expect(ReadingExtractor.best(from: ["ABC", "車"], heads: ["ご"])?.rank == 2)
    }

    @Test func best_rank_isPositionOfAdoptedCandidate() {
        // 同じ文字列が2つあっても、最初に当てはまった位置を返す
        #expect(ReadingExtractor.best(from: ["車", "ごま", "ごま"], heads: ["ご"])?.rank == 2)
    }
}
