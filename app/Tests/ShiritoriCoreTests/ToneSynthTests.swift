import Testing
@testable import ShiritoriCore

/// 効果音の音そのもの（設計書 §5.7）。音源ファイルを持たず、短い音をその場で作る
@Suite struct ToneSynthTests {
    static let effects: [SoundEffect] = [.correct, .retry, .newRecord]

    /// 子供の次の番を待たせないよう、どの音も 0.5 秒以内に終わる
    @Test(arguments: effects)
    func tones_eachEffectIsShort(effect: SoundEffect) {
        let total = ToneSynth.tones(for: effect).reduce(0) { $0 + $1.duration }
        #expect(total > 0)
        #expect(total <= 0.5)
    }

    @Test func tones_newRecordRises() {
        let frequencies = ToneSynth.tones(for: .newRecord).map(\.frequency)
        #expect(frequencies.count >= 2)
        #expect(zip(frequencies, frequencies.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test func samples_lengthMatchesDuration() {
        let samples = ToneSynth.samples(for: [Tone(frequency: 440, duration: 0.1)], sampleRate: 44100)
        #expect(samples.count == 4410)
    }

    /// 読み上げの声より大きくしない
    @Test(arguments: effects)
    func samples_staysWithinVolume(effect: SoundEffect) {
        let samples = ToneSynth.samples(for: ToneSynth.tones(for: effect), sampleRate: 44100)
        #expect(samples.allSatisfy { abs($0) <= 0.3 })
        #expect(samples.contains { abs($0) > 0.1 }, "音が小さすぎて聞こえない")
    }

    /// 音の切れ目で「プツッ」と鳴らないよう、どの音も終わりで音量が 0 近くまで下がる
    @Test(arguments: effects)
    func samples_endsSilent(effect: SoundEffect) {
        let sampleRate = 44100.0
        let tones = ToneSynth.tones(for: effect)
        let samples = ToneSynth.samples(for: tones, sampleRate: sampleRate)
        var end = 0
        for tone in tones {
            end += Int(tone.duration * sampleRate)
            #expect(abs(samples[end - 1]) < 0.01)
        }
    }
}
