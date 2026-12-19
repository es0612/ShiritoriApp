import SwiftUI

/// つながりのカード 1 枚に書く文字を、3 つに分ける（つなぎの文字を色の丸で囲むため）。
///
/// 前の言葉の「おしり」と次の言葉の「あたま」が同じ色の丸になり、字が読めない子でも
/// 「ここと ここが つながった」と目で追えるようにする。並びの最初の言葉にはあたまの丸を、
/// 最後の言葉にはおしりの丸を付けない（つながる相手がいないため）
struct ChainCardText: Equatable {
    let head: String?
    let body: String
    let tail: String?

    static func split(_ reading: String, isFirst: Bool, isLast: Bool) -> ChainCardText {
        var rest = Substring(reading)
        let head = (!isFirst && !rest.isEmpty) ? String(rest.removeFirst()) : nil
        let tail = (!isLast && !rest.isEmpty) ? String(rest.removeLast()) : nil
        return ChainCardText(head: head, body: String(rest), tail: tail)
    }

    /// カードに出す形。長い読みは、丸の字（本物のあたまとおしり）を残したまま、間だけを縮める。
    /// 先に縮めてから分けると、おしりの丸が「…」になり、次のカードのあたまと対応しなくなるため
    static func display(_ reading: String, isFirst: Bool, isLast: Bool, limit: Int = Phrases.readingLimit) -> ChainCardText {
        let parts = split(reading, isFirst: isFirst, isLast: isLast)
        let rings = (parts.head == nil ? 0 : 1) + (parts.tail == nil ? 0 : 1)
        return ChainCardText(head: parts.head, body: Phrases.shortened(parts.body, limit: max(limit - rings, 1)), tail: parts.tail)
    }
}

/// つながりをカードで並べる。あそぶ画面は直近の数枚を 1 行で、おわりの画面は全部を折り返して出す
struct ChainCardsView: View {
    let words: [String]
    /// カードの文字の大きさ
    var size: CGFloat = 24
    /// true なら折り返して全部並べる。false なら 1 行で、入りきらない分は小さくする
    var wraps = false
    /// true なら、最後のカードのおしりにも丸を付ける（この後に大きく出す言葉へ続くとき）
    var continues = false
    /// true なら、最初のカードがこの回の最初の言葉（あたまに丸を付けない）。
    /// 直近の数枚だけを出すときは、左端のカードも画面の外の言葉とつながっているので false にする
    var startsChain = true
    @Environment(\.theme) private var theme

    var body: some View {
        Group {
            if wraps {
                FlowLayout(spacing: 8, lineSpacing: 10) { cards }
            } else {
                HStack(spacing: 6) { cards }
                    .minimumScaleFactor(0.5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Phrases.chainAccessibility(words))
        .accessibilityHidden(words.isEmpty)
    }

    @ViewBuilder
    private var cards: some View {
        // 矢印とカードを 1 つにまとめ、折り返しで矢印だけが行の端に残らないようにする
        ForEach(Array(words.enumerated()), id: \.offset) { index, word in
            HStack(spacing: 6) {
                if index > 0 {
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: size * 0.45))
                        .foregroundStyle(theme.accent.opacity(0.55))
                }
                card(word, isFirst: startsChain && index == 0, isLast: !continues && index == words.count - 1)
            }
        }
    }

    private func card(_ word: String, isFirst: Bool, isLast: Bool) -> some View {
        let parts = ChainCardText.display(word, isFirst: isFirst, isLast: isLast)
        return HStack(spacing: 1) {
            if let head = parts.head { ring(head) }
            Text(parts.body)
            if let tail = parts.tail { ring(tail) }
        }
        .font(theme.font(size, .bold))
        .lineLimit(1)
        .padding(.horizontal, size * 0.45)
        .padding(.vertical, size * 0.3)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: size * 0.5, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: size * 0.5, style: .continuous).strokeBorder(theme.cardBorder, lineWidth: 2))
    }

    /// つなぎの文字。同じ色の丸で、前後のカードの文字を結ぶ
    private func ring(_ character: String) -> some View {
        Text(character)
            .foregroundStyle(.white)
            .frame(minWidth: size * 1.25, minHeight: size * 1.25)
            .background(Circle().fill(theme.accent))
    }
}

/// 子の幅に合わせて、左から並べて折り返す
struct FlowLayout: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + lineSpacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            // 行ごとに真ん中へ寄せる
            var x = bounds.minX + (bounds.width - row.width) / 2
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y + (row.height - size.height) / 2), proposal: .unspecified)
                x += size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let extra = rows[rows.count - 1].indices.isEmpty ? size.width : size.width + spacing
            if rows[rows.count - 1].width + extra > width, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            let added = rows[rows.count - 1].indices.isEmpty ? size.width : size.width + spacing
            rows[rows.count - 1].indices.append(index)
            rows[rows.count - 1].width += added
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
        }
        return rows.filter { !$0.indices.isEmpty }
    }
}

#if DEBUG
#Preview {
    VStack(spacing: 24) {
        ChainCardsView(words: ["りんご", "ごりら", "らっぱ"])
        ChainCardsView(words: ["りんご", "ごりら", "らっぱ", "ぱんだ", "だんご", "ごま"], wraps: true)
    }
    .padding()
    .environment(\.theme, .sunny)
}
#endif
