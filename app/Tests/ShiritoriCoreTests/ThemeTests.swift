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

    @Test func candidates_haveUniqueNames() {
        let names = Theme.candidates.map(\.name)
        #expect(Set(names).count == names.count)
        #expect(names.count >= 2)
    }
}
