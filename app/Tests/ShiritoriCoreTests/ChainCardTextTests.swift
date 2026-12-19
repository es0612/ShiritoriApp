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

    /// 長い読みは間だけを縮め、丸の字は本物のあたまとおしりのまま（「…」を丸に入れない）
    @Test func display_longReading_keepsRealTailInRing() {
        let card = ChainCardText.display("ちょこれーとけーき", isFirst: false, isLast: false)
        #expect(card == ChainCardText(head: "ち", body: "ょこれーとけ…", tail: "き"))
    }

    @Test func display_shortReading_isSameAsSplit() {
        #expect(ChainCardText.display("ごりら", isFirst: false, isLast: false) == ChainCardText.split("ごりら", isFirst: false, isLast: false))
    }

    /// 最初の言葉は丸が 1 つなので、そのぶん間を長く残す（丸と合わせて 8 文字）
    @Test func display_firstWord_keepsMoreBody() {
        let card = ChainCardText.display("ちょこれーとけーき", isFirst: true, isLast: false)
        #expect(card == ChainCardText(head: nil, body: "ちょこれーとけ…", tail: "き"))
    }

    /// 末尾の「ー」は飛ばして、その前の字を丸にする（しりとりのルールと同じ。こーひー の次は「ひ」）
    @Test func longVowelEnding_ringsCharacterBeforeIt() {
        #expect(ChainCardText.split("こーひー", isFirst: false, isLast: false) == ChainCardText(head: "こ", body: "ー", tail: "ひ", trailer: "ー"))
    }

    /// 小さい字で終わる言葉は、言葉の通りに小さい字を丸にする（つぎは「や」から、は大きく出す画面の下の文で伝える）
    @Test func smallKanaEnding_ringsSmallKana() {
        #expect(ChainCardText.split("でんしゃ", isFirst: false, isLast: false) == ChainCardText(head: "で", body: "んし", tail: "ゃ"))
    }

    /// 「ー」だけが残るときは丸を付けない
    @Test func onlyLongVowelLeft_hasNoTailRing() {
        #expect(ChainCardText.split("あー", isFirst: false, isLast: false) == ChainCardText(head: "あ", body: "ー", tail: nil))
    }

    /// 縮めるときは「ー」の分も上限に数える
    @Test func display_longVowelEnding_countsTrailer() {
        let card = ChainCardText.display("ちょこれーとけーきー", isFirst: false, isLast: false)
        #expect(card == ChainCardText(head: "ち", body: "ょこれーと…", tail: "き", trailer: "ー"))
    }
}
