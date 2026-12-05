#if os(iOS)
import AVFoundation

/// 効果音を iPhone で鳴らす。音は `ToneSynth` がその場で作る（音源ファイルなし）。
///
/// 3 種の音は最初に作っておき、`play` はバッファを渡して鳴らし始めるだけで待たない。
/// 失敗してもあそびは止めない（効果音は無くても遊べる）。OS に依存するので、
/// ユニットテストは無く、実機で確かめるまでは validating（CLAUDE.md §7）
@MainActor
public final class ToneSoundPlayer: SoundPlaying {
    private static let sampleRate = 44100.0

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format: AVAudioFormat
    private var buffers: [SoundEffect: AVAudioPCMBuffer] = [:]

    public init() {
        // 1 チャンネルで作り、ミキサーで端末の出力に合わせて変換させる
        format = AVAudioFormat(standardFormatWithSampleRate: Self.sampleRate, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        for effect in [SoundEffect.correct, .retry, .newRecord] {
            buffers[effect] = Self.makeBuffer(for: effect, format: format)
        }
    }

    public func play(_ effect: SoundEffect) {
        guard let buffer = buffers[effect] else { return }
        do {
            // 声（SystemSpeaker）と聞き取りと同じ設定にそろえる。消音スイッチが入っていても鳴る
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try audioSession.setActive(true)
            // 聞き取りの切り替えや割り込みでエンジンが止まることがあるので、鳴らすたびに確かめる
            if !engine.isRunning {
                try engine.start()
            }
            player.scheduleBuffer(buffer, at: nil, options: .interrupts)
            player.play()
        } catch {
            AppLog.play.error("効果音を鳴らせない: \(String(describing: error), privacy: .public)")
        }
    }

    private static func makeBuffer(for effect: SoundEffect, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let samples = ToneSynth.samples(for: ToneSynth.tones(for: effect), sampleRate: sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { channel.update(from: $0.baseAddress!, count: samples.count) }
        return buffer
    }
}
#endif
