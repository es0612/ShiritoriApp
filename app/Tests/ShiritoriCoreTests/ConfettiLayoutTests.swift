import Testing
@testable import ShiritoriCore

/// 紙吹雪の紙の並び（設計書 §5.2-6）。描く部分と切り離し、並びだけを確かめる
@Suite struct ConfettiLayoutTests {
    @Test func pieces_countMatches() {
        var rng = SeededGenerator(seed: 1)
        #expect(ConfettiLayout.pieces(count: 60, colorCount: 5, using: &rng).count == 60)
    }

    @Test func pieces_staysInRanges() {
        var rng = SeededGenerator(seed: 2)
        let pieces = ConfettiLayout.pieces(count: 200, colorCount: 5, using: &rng)
        #expect(pieces.allSatisfy { (0...1).contains($0.x) })
        #expect(pieces.allSatisfy { (0...0.8).contains($0.delay) })
        #expect(pieces.allSatisfy { (0.6...1.2).contains($0.speed) })
        #expect(pieces.allSatisfy { (0..<5).contains($0.colorIndex) })
        // 全部が同じ色・同じ場所にならない
        #expect(Set(pieces.map(\.colorIndex)).count == 5)
    }

    @Test func pieces_sameSeedSameLayout() {
        var first = SeededGenerator(seed: 3)
        var second = SeededGenerator(seed: 3)
        #expect(ConfettiLayout.pieces(count: 30, colorCount: 4, using: &first)
            == ConfettiLayout.pieces(count: 30, colorCount: 4, using: &second))
    }
}
