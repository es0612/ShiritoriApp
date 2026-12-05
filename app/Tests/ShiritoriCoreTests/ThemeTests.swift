import Testing
@testable import ShiritoriCore

/// 見た目の案の選び方（M2 部分 C）。色そのものは Simulator の撮影で見比べる
@Suite struct ThemeTests {
    @Test func named_findsEachCandidate() {
        for theme in Theme.candidates {
            #expect(Theme.named(theme.name) == theme)
        }
    }

    @Test func named_unknownFallsBackToStandard() {
        #expect(Theme.named("nosuch") == .standard)
        #expect(Theme.named(nil) == .standard)
    }

    /// 標準の案は、画面全体のボタンの色と文字色を変えない（変えると M1 と見た目がずれる）
    @Test func standard_leavesSystemColors() {
        #expect(Theme.standard.buttonTint == nil)
        #expect(Theme.standard.onAccent == nil)
        #expect(Theme.standard.text == nil)
    }

    /// 2026-12-05 に確認ページで選ばれた案
    @Test func chosen_isSunny() {
        #expect(Theme.chosen == .sunny)
    }

    @Test func candidates_haveUniqueNames() {
        let names = Theme.candidates.map(\.name)
        #expect(Set(names).count == names.count)
        #expect(names.count >= 2)
    }
}
