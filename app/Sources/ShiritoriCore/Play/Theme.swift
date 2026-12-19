import SwiftUI

/// 画面の色と書体を 1 か所に集める（M2 部分 C）。各画面は `@Environment(\.theme)` だけを見る。
///
/// 案を並べて Simulator で撮り、オーナーが確認ページで選ぶ。選ばれた案を `Theme.standard` にする（計画 Task 9）
public struct Theme: Equatable, Sendable {
    /// 起動引数 `-theme <name>` と確認ページで使う名前
    public let name: String
    /// 背景。nil なら端末の明暗に合わせた標準の背景
    let background: Color?
    /// nil なら標準の文字色。枠だけのボタンは文字色から地の色を作るので、標準の案では指定しない
    let text: Color?
    /// つながりの表示など、控えめにする文字
    let subText: Color
    /// ボタンと、次に使う文字の強調
    let accent: Color
    /// 画面全体のボタンの色。標準の案は nil（指定すると、枠だけのボタンの地の色が変わるため）
    var buttonTint: Color? { background == nil ? nil : accent }
    /// 塗りつぶしのボタンの文字色。案が文字色を決めているとき、その色がボタンにまで及ばないよう白に戻す
    var onAccent: Color? { text == nil ? nil : .white }
    /// 聞いている間のマイクのボタン
    let listening: Color
    /// nil なら端末の明暗に合わせる。背景を決める案は、明るい表示に固定する
    let colorScheme: ColorScheme?

    /// つながりのカードの地。案が背景を決めているときは白いカードを載せ、標準の案は薄い灰色にする
    var cardBackground: Color { background == nil ? Color.gray.opacity(0.14) : .white }
    /// カードのふち
    var cardBorder: Color { accent.opacity(0.35) }

    /// 書体はどの案も丸ゴシック。大きさと太さは画面ごとに決める
    func font(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    /// 今のまま（M1 の見た目）。端末の明暗に合わせる
    public static let standard = Theme(
        name: "standard", background: nil, text: nil, subText: .secondary,
        accent: .accentColor, listening: .red, colorScheme: nil
    )

    /// ひだまり: クリーム色の背景に、濃いオレンジのボタン
    public static let sunny = Theme(
        name: "sunny", background: Color(red: 1.0, green: 0.965, blue: 0.878),
        text: Color(red: 0.29, green: 0.23, blue: 0.16), subText: Color(red: 0.54, green: 0.48, blue: 0.40),
        accent: Color(red: 0.85, green: 0.38, blue: 0.0), listening: Color(red: 0.85, green: 0.20, blue: 0.24),
        colorScheme: .light
    )

    /// そら: 水色の背景に、緑のボタン
    public static let sky = Theme(
        name: "sky", background: Color(red: 0.90, green: 0.957, blue: 1.0),
        text: Color(red: 0.11, green: 0.21, blue: 0.34), subText: Color(red: 0.35, green: 0.44, blue: 0.53),
        accent: Color(red: 0.10, green: 0.58, blue: 0.26), listening: Color(red: 0.85, green: 0.20, blue: 0.24),
        colorScheme: .light
    )

    public static let candidates: [Theme] = [.standard, .sunny, .sky]

    /// アプリで使う案。2026-12-05 にオーナーが確認ページで「ひだまり」を選んだ
    public static let chosen: Theme = .sunny

    /// 名前から案を選ぶ。知らない名前は標準にする
    public static func named(_ name: String?) -> Theme {
        candidates.first { $0.name == name } ?? .standard
    }
}

extension EnvironmentValues {
    @Entry var theme: Theme = .standard
}

/// 色が決まっているときだけ文字色を変える。nil なら何もしない（標準の案の見た目を変えないため）
struct TextColor: ViewModifier {
    let color: Color?

    func body(content: Content) -> some View {
        if let color {
            content.foregroundStyle(color)
        } else {
            content
        }
    }
}
