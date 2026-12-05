/// 効果音の種類（設計書 §5.7: 正解・言い直し・記録更新の 3 種）
public enum SoundEffect: Sendable, Equatable {
    case correct
    case retry
    case newRecord
}

/// 効果音を鳴らす。鳴らし始めたらすぐ戻る（台詞の読み上げを待たせない）。
///
/// 画面の状態（ViewModel）はこのプロトコル越しに鳴らすので、テストでは鳴らした記録だけ取る偽物に差し替えられる。
@MainActor
public protocol SoundPlaying: AnyObject {
    func play(_ effect: SoundEffect)
}

/// 何も鳴らさない。プレビューと、本物の効果音が使えないときに使う
@MainActor
public final class SilentSoundPlayer: SoundPlaying {
    public init() {}
    public func play(_ effect: SoundEffect) {}
}
