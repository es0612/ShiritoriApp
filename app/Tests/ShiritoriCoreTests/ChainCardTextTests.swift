import Testing
@testable import ShiritoriCore

struct ChainCardTextTests {
    @Test func middleWord_ringsHeadAndTail() {
        #expect(ChainCardText.split("ごりら", isFirst: false, isLast: false) == ChainCardText(head: "ご", body: "り", tail: "ら"))
    }

    /// 最初の言葉はつながる前の相手がいないので、あたまに丸を付けない
    @Test func firstWord_ringsOnlyTail() {
        #expect(ChainCardText.split("りんご", isFirst: true, isLast: false) == ChainCardText(head: nil, body: "りん", tail: "ご"))
    }

    /// 最後の言葉（いまの言葉）は次がまだないので、おしりに丸を付けない
    @Test func lastWord_ringsOnlyHead() {
        #expect(ChainCardText.split("らっぱ", isFirst: false, isLast: true) == ChainCardText(head: "ら", body: "っぱ", tail: nil))
    }

    @Test func onlyWord_hasNoRings() {
        #expect(ChainCardText.split("りんご", isFirst: true, isLast: true) == ChainCardText(head: nil, body: "りんご", tail: nil))
    }

    /// 1 文字の言葉は、あたまに使ったら、おしりには使わない（同じ字を 2 回出さない）
    @Test func oneCharacterWord_doesNotRepeatCharacter() {
        #expect(ChainCardText.split("え", isFirst: false, isLast: false) == ChainCardText(head: "え", body: "", tail: nil))
    }

    @Test func emptyReading_staysEmpty() {
        #expect(ChainCardText.split("", isFirst: false, isLast: false) == ChainCardText(head: nil, body: "", tail: nil))
    }
}
