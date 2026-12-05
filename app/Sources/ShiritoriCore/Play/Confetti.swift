import SwiftUI

/// 紙吹雪の紙 1 枚
struct ConfettiPiece: Equatable {
    /// 横の位置（画面の幅に対する割合 0...1）
    let x: Double
    /// 落ち始めるまでの秒数（0...0.8）。全部が同時に落ちないように
    let delay: Double
    /// 落ちる速さ（画面の高さ／秒。0.6...1.2）
    let speed: Double
    let colorIndex: Int
    /// 傾き（ラジアン）
    let rotation: Double
}

/// 紙の並びを決める。乱数を外から渡すので、テストでは同じ並びを再現できる
enum ConfettiLayout {
    static func pieces<R: RandomNumberGenerator>(count: Int, colorCount: Int, using rng: inout R) -> [ConfettiPiece] {
        (0..<count).map { _ in
            ConfettiPiece(
                x: Double.random(in: 0...1, using: &rng),
                delay: Double.random(in: 0...0.8, using: &rng),
                speed: Double.random(in: 0.6...1.2, using: &rng),
                colorIndex: Int.random(in: 0..<max(colorCount, 1), using: &rng),
                rotation: Double.random(in: 0...(2 * .pi), using: &rng)
            )
        }
    }
}

/// 記録を更新したときの紙吹雪（設計書 §5.2-6）。描くだけで、状態は持たない。
///
/// 「動きを減らす」が オン のときは、時間で動かさず、紙を画面の上半分に止めて描く
struct ConfettiView: View {
    private static let colors: [Color] = [.red, .orange, .yellow, .green, .blue]
    /// 最後の紙が画面の下に抜けるまでの長さ（遅れ 0.8 秒 + 遅い紙で約 1.7 秒）より少し長く
    private static let duration = 3.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pieces: [ConfettiPiece] = {
        var rng = SystemRandomNumberGenerator()
        return ConfettiLayout.pieces(count: 60, colorCount: ConfettiView.colors.count, using: &rng)
    }()
    @State private var startDate = Date()
    @State private var isDone = false

    var body: some View {
        Group {
            if reduceMotion {
                Canvas { context, size in draw(in: &context, size: size, elapsed: nil) }
            } else {
                // 落ち切ったら止める。画面に出ている間ずっと描き直さないため
                TimelineView(.animation(paused: isDone)) { timeline in
                    Canvas { context, size in
                        draw(in: &context, size: size, elapsed: timeline.date.timeIntervalSince(startDate))
                    }
                }
                .task {
                    try? await Task.sleep(for: .seconds(Self.duration))
                    isDone = true
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// elapsed が nil のときは止まった絵（紙を上半分に散らす）
    private func draw(in context: inout GraphicsContext, size: CGSize, elapsed: Double?) {
        let pieceSize = CGSize(width: 10, height: 16)
        for piece in pieces {
            let y: Double
            if let elapsed {
                let fallTime = elapsed - piece.delay
                guard fallTime >= 0 else { continue }
                y = -pieceSize.height + fallTime * piece.speed * size.height
                guard y < size.height + pieceSize.height else { continue }
            } else {
                y = piece.delay / 0.8 * size.height / 2
            }
            var pieceContext = context
            pieceContext.translateBy(x: piece.x * size.width, y: y)
            pieceContext.rotate(by: .radians(piece.rotation + (elapsed ?? 0) * piece.speed * 4))
            let rect = CGRect(origin: CGPoint(x: -pieceSize.width / 2, y: -pieceSize.height / 2), size: pieceSize)
            pieceContext.fill(Path(rect), with: .color(Self.colors[piece.colorIndex]))
        }
    }
}

#if DEBUG
#Preview {
    ConfettiView()
}
#endif
