import Foundation

/// 1 つの音（高さと長さ）
public struct Tone: Equatable, Sendable {
    public let frequency: Double
    public let duration: Double

    public init(frequency: Double, duration: Double) {
        self.frequency = frequency
        self.duration = duration
    }
}

/// 効果音を音源ファイルなしで作る（設計書 §5.7）。
///
/// 音源を持たないので、ライセンスの確認が要らず、アプリも大きくならない。
/// 純粋な関数なので、鳴らす部分（`ToneSoundPlayer`）と切り離して macOS のテストで確かめられる
public enum ToneSynth {
    /// 読み上げの声より小さくする
    static let volume: Float = 0.3
    /// 各音の始まりと終わりで音量を上げ下げする長さ。急に切ると「プツッ」と鳴るため
    static let fadeDuration = 0.01

    private static let c6 = 1046.5, e6 = 1318.5, g6 = 1568.0, g5 = 784.0

    public static func tones(for effect: SoundEffect) -> [Tone] {
        switch effect {
        case .correct: [Tone(frequency: c6, duration: 0.12), Tone(frequency: e6, duration: 0.12)]
        case .retry: [Tone(frequency: g5, duration: 0.18)]
        case .newRecord: [Tone(frequency: c6, duration: 0.12), Tone(frequency: e6, duration: 0.12), Tone(frequency: g6, duration: 0.12)]
        }
    }

    /// 音を順につないだ波形（-volume〜volume）。音ごとに始まりと終わりの 10ms で音量を上げ下げする
    public static func samples(for tones: [Tone], sampleRate: Double) -> [Float] {
        var result: [Float] = []
        let fadeCount = Int(fadeDuration * sampleRate)
        for tone in tones {
            let count = Int(tone.duration * sampleRate)
            for index in 0..<count {
                let fromStart = index, toEnd = count - 1 - index
                let envelope = Float(min(1, Double(min(fromStart, toEnd)) / Double(max(fadeCount, 1))))
                let phase = 2 * Double.pi * tone.frequency * Double(index) / sampleRate
                result.append(volume * envelope * Float(sin(phase)))
            }
        }
        return result
    }
}
