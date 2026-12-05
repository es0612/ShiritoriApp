import Testing
@testable import ShiritoriCore

struct PhrasesTests {
    /// 読みが無いまま「正しい」になったときの予備の台詞（起きない経路）。空文字を話して待たせないため、M1 の言い方を残す（#16-7）
    @Test func countedUp_saysTheChainCount() {
        #expect(Phrases.countedUp(3) == "3かいめ！")
    }

    @Test func best_and_newRecord() {
        #expect(Phrases.best(5) == "さいこう 5かい")
        #expect(Phrases.newRecord == "さいこう きろく！")
    }

    // MARK: - #16 の 1〜3（M2 部分 C）

    @Test func shortened_keepsShortReading() {
        #expect(Phrases.shortened("りんご") == "りんご")
        #expect(Phrases.shortened("ちょこれーとけ") == "ちょこれーとけ", "8 文字ちょうどは縮めない")
    }

    @Test func shortened_cutsLongReading() {
        #expect(Phrases.shortened("ちょこれーとけーき") == "ちょこれーとけー…")
    }

    @Test func chainDisplay_shortensEachReading() {
        #expect(Phrases.chainDisplay(["りんご", "ごりらのあかちゃんだよ"]) == "りんご → ごりらのあかちゃ…")
    }

    /// VoiceOver ではアプリの言葉と並んで読まれるので、つながりだと分かる前置きを付ける
    @Test func chainAccessibility_hasPrefix() {
        #expect(Phrases.chainAccessibility(["りんご", "ごりら"]) == "これまでの ことば、りんご、ごりら")
    }

    /// 長い読みは読み上げでも縮める。「…」は「てんてんてん」と読まれやすいので付けない
    @Test func chainAccessibility_cutsLongReadingWithoutEllipsis() {
        #expect(Phrases.chainAccessibility(["りんご", "ごりらのあかちゃんだよ"]) == "これまでの ことば、りんご、ごりらのあかちゃ")
    }
}
