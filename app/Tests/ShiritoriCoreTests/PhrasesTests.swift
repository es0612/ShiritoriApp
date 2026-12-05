import Testing
@testable import ShiritoriCore

struct PhrasesTests {
    /// 読みが無いまま「正しい」になったときの予備の台詞（起きない経路）。空文字を話して待たせないため、M1 の言い方を残す（#16-7）
    @Test func countedUp_saysTheChainCount() {
        #expect(Phrases.countedUp(3) == "3かいめ！")
    }
}
