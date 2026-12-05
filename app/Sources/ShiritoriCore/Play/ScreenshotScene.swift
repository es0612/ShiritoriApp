#if DEBUG
import Foundation

/// Simulator で画面を撮るための場面（DEBUG ビルドだけ）。
///
/// `xcrun simctl launch <端末> <bundle id> -scene finished` のように起動引数で渡す。
/// Simulator はタップできないので、偽物の聞き手・話し手を使い、ViewModel の今の操作だけで場面まで進める。
/// 出る言葉は毎回同じ（りんご → ごりら → らっぱ）にして、見た目の案どうしを並べて比べられるようにする
enum ScreenshotScene: String {
    case title, play, finished, denied

    /// 起動引数（UserDefaults の引数ドメイン）から読む。保存はされない
    static var current: ScreenshotScene? {
        UserDefaults.standard.string(forKey: "scene").flatMap(ScreenshotScene.init(rawValue:))
    }

    private static let recordsSuite = "ScreenshotScene"

    @MainActor
    func makeViewModel() -> PlayViewModel {
        // 記録は起動ごとに消す。タイトルは「さいこう ○かい」が出るよう、記録を入れておく
        let defaults = UserDefaults(suiteName: Self.recordsSuite)!
        defaults.removePersistentDomain(forName: Self.recordsSuite)
        let records = BestRecordStore(defaults: defaults)
        if self == .title { records.submit(5) }

        let viewModel = PlayViewModel(
            // 「りんご」だけが行き止まりでないので、最初の言葉は必ず「りんご」。「ごりら」の次は「らっぱ」だけ
            bank: WordBank(words: ["りんご", "ごま", "ごみ", "ごぼう", "ごりら", "ごむ", "らっぱ"].map { Word(reading: $0) }),
            listener: ScriptedListener(availability: self == .denied ? .denied : .ready, answers: [["ゴリラ"]]),
            speaker: SilentSpeaker(),
            sound: SilentSoundPlayer(),
            records: records
        )
        Task { await run(on: viewModel) }
        return viewModel
    }

    @MainActor
    private func run(on viewModel: PlayViewModel) async {
        switch self {
        case .title:
            return
        case .denied:
            await viewModel.startTapped()
        case .play:
            await viewModel.startTapped()
            await viewModel.micTapped()
        case .finished:
            await viewModel.startTapped()
            await viewModel.micTapped()
            viewModel.finishTapped()
        }
    }
}

/// 決めた答えを順に返す聞き手
private final class ScriptedListener: SpeechListening, @unchecked Sendable {
    private let availability: ListeningAvailability
    private var answers: [[String]]

    init(availability: ListeningAvailability, answers: [[String]]) {
        self.availability = availability
        self.answers = answers
    }

    func prepare() async -> ListeningAvailability { availability }

    func listen(hints: [String]) async throws -> [String] {
        answers.isEmpty ? [] : answers.removeFirst()
    }
}

@MainActor
private final class SilentSpeaker: SpeechSpeaking {
    func speak(_ text: String) async {}
    func stop() {}
}
#endif
