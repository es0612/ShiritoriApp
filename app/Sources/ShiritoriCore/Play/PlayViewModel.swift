import Observation

/// あそぶ画面の状態と、操作に対する動き。
///
/// 旧版は状態が複数の管理クラスとタイマーに散らばり、「ターンが切り替わらない」などの
/// 不具合が収まらなかった。ここでは状態を `phase` 1つにまとめ、待つ処理（聞く・話す）は
/// プロトコル越しに呼ぶ。テストでは偽物を渡して、時間を待たずに全経路を確かめる。
@MainActor
@Observable
public final class PlayViewModel {
    public enum Phase: Equatable, Sendable {
        case title
        /// 許可が無い、または端末が非対応で、あそべない
        case unavailable(ListeningAvailability)
        case appSpeaking
        case waitingForChild
        case listening
        case finished

        /// 自動ロックを止めて、画面をつけたままにするか（#49）。
        /// あそんでいる間は 1 往復に 1 回しか画面に触らず、子供が考え込むと途中で画面が消えてしまうため。
        /// あそんでいないときは、電池を減らさないよう端末の設定どおりに戻す
        var keepsScreenAwake: Bool {
            switch self {
            case .appSpeaking, .waitingForChild, .listening: true
            case .title, .unavailable, .finished: false
            }
        }
    }

    public private(set) var phase: Phase = .title
    /// いま場に出ているアプリの言葉
    public private(set) var appWord: Word?
    /// 子供が次に使う文字
    public private(set) var headLabel = ""
    /// 認識エンジンが返した文字列そのまま（「車」のように漢字のことがある）。ログと確認用
    public private(set) var heard: String?
    /// 「きこえた」として画面に出す読み（ひらがな）
    public private(set) var heardReading: String?
    public private(set) var lastVerdict: Verdict?
    public private(set) var chainCount = 0
    /// 画面に出す言葉のつながり（直近 3 つ）。親子が往復を目で追えるようにする（M1.5）
    public private(set) var recentChain: [String] = []
    /// この回のつながり全部（おわりの画面で並べる）
    public private(set) var chain: [String] = []
    public private(set) var stats = SessionStats()
    /// 聞き取りを始められなかった回数（通話中、音声エンジンの起動失敗など）。「聞こえなかった」とは分けて数える
    public private(set) var listenFailures = 0
    /// 「ちがうよ」を押せるか。直前の聞き取りがあり、次のマイクをまだ押していないとき
    public private(set) var canUndo = false
    /// 端末に残っている最高記録。タイトルに「さいこう ○かい」として出す（設計書 §5.1）
    public private(set) var bestRecord: Int
    /// いまのおわりで最高記録を更新したか。紙吹雪と「さいこう きろく！」を出す（設計書 §5.2-6）
    public private(set) var isNewRecord = false
    /// この回を始めたときの最高記録。記録はあそびの途中でも保存するので（#39）、
    /// 「さいこう きろく！」を出すかは、保存の結果ではなくこの値と比べて決める
    private var bestAtStart: Int

    private var session: ShiritoriSession
    private let bank: WordBank
    private let listener: any SpeechListening
    private let speaker: any SpeechSpeaking
    private let sound: any SoundPlaying
    private let records: BestRecordStore
    private var random: AnyRandom

    /// 進行中の流れの世代。「ちがうよ」「おしまい」などで流れを打ち切るたびに増やす。
    /// 待ち（聞く・話す）から戻ったとき、世代が変わっていたら、その流れは何も書き換えずに終わる。
    private var generation = 0
    /// 進行中の聞き取り。流れを打ち切るときにキャンセルして、マイクをすぐ離す
    private var listenTask: Task<[String], Error>?

    public init(
        bank: WordBank,
        listener: any SpeechListening,
        speaker: any SpeechSpeaking,
        sound: any SoundPlaying,
        records: BestRecordStore,
        randomSource: any RandomNumberGenerator = SystemRandomNumberGenerator()
    ) {
        self.bank = bank
        self.listener = listener
        self.speaker = speaker
        self.sound = sound
        self.records = records
        self.bestRecord = records.best
        self.bestAtStart = records.best
        self.session = ShiritoriSession(bank: bank)
        self.random = AnyRandom(base: randomSource)
    }

    // MARK: - 操作

    /// 「はじめる」「もういっかい」。許可を確かめ、最初の言葉を言って子供の番にする。
    public func startTapped() async {
        switch phase {
        case .title, .finished, .unavailable: break
        case .appSpeaking, .waitingForChild, .listening: return
        }
        let flow = beginFlow()

        let availability = await listener.prepare()
        guard isCurrent(flow) else { return }
        guard availability == .ready else {
            AppLog.play.info("あそべない: \(String(describing: availability), privacy: .public)")
            setPhase(.unavailable(availability))
            return
        }

        heard = nil
        heardReading = nil
        lastVerdict = nil
        canUndo = false
        listenFailures = 0
        isNewRecord = false
        bestAtStart = records.best
        guard let first = session.start(using: &random) else {
            // 辞書が空。同梱の辞書では起きないが、落とさずに終える
            syncFromSession()
            await say(Phrases.outOfWords)
            guard isCurrent(flow) else { return }
            finish()
            return
        }
        syncFromSession()
        await say(Phrases.appWord(first.reading))
        guard isCurrent(flow) else { return }
        setPhase(.waitingForChild)
    }

    /// マイクボタン。子供の番のときだけ動く（連打や、アプリが話している最中の操作は無視する）。
    public func micTapped() async {
        guard phase == .waitingForChild else { return }
        let flow = beginFlow()
        canUndo = false
        // 次のマイクを押したら、直前の正解はもう「ちがうよ」で取り消せない。ここで記録に残す。
        // 「おしまい」を押さずにアプリを閉じた回も、確定した分は最高記録に残るようにするため（#39）。
        // 取り消せるうちに保存すると、聞き間違いの正解まで記録に入る
        records.submit(chainCount)
        setPhase(.listening)

        let heads = session.heads
        // 聞き取りは別のタスクにして持っておく。「おしまい」などで流れを打ち切るときに
        // キャンセルできないと、画面を離れたあとも数秒マイクが開いたままになる
        let listener = self.listener
        let hints = bank.hints(for: heads)
        let task = Task { try await listener.listen(hints: hints) }
        listenTask = task
        let candidates: [String]
        do {
            candidates = try await task.value
        } catch let setup as ListeningSetupRequired {
            guard isCurrent(flow) else { return }
            // Siri・音声入力がオフなど、端末の設定のせいで聞き取れない。子供に言い直しを続けさせず、
            // 親が直せる画面にする。「きこえなかった」「きけなかった」のどちらにも数えない（#19 (c)）
            // 想定内の失敗なので info（CLAUDE.md §4）
            AppLog.play.info("設定のせいで あそべない: \(String(describing: setup.availability), privacy: .public)")
            listenTask = nil
            heard = nil
            heardReading = nil
            lastVerdict = nil
            setPhase(.unavailable(setup.availability))
            return
        } catch {
            guard isCurrent(flow) else { return }
            // 通話の割り込みなどで聞き取りを始められなかった。固まらせず、子供の番に戻す。
            // 「聞こえなかった」とは区別する（子供のせいではなく、聞き取れずの数も汚さないため）
            AppLog.play.error("聞き取り失敗: \(String(describing: error), privacy: .public)")
            listenTask = nil
            listenFailures += 1
            heard = nil
            heardReading = nil
            lastVerdict = nil
            await say(Phrases.cannotListen)
            guard isCurrent(flow) else { return }
            setPhase(.waitingForChild)
            return
        }
        guard isCurrent(flow) else { return }
        listenTask = nil

        let best = ReadingExtractor.best(from: candidates, heads: heads)
        let verdict = session.submit(reading: best?.reading)
        heard = best?.heard
        heardReading = best?.reading
        lastVerdict = verdict
        canUndo = true
        syncFromSession()
        // 後から H1（ヒントの言葉に寄る）を確かめるため、候補すべてと、何番目を採ったかを残す（M1.5）
        let adopted = best.map { "\($0.rank)番目" } ?? "なし"
        AppLog.play.debug("判定: 次の文字=\(heads, privacy: .public) 候補=\(candidates, privacy: .public) 採用=\(adopted, privacy: .public) きこえた=\(best?.heard ?? "（なし）", privacy: .public) 読み=\(best?.reading ?? "（なし）", privacy: .public) → \(String(describing: verdict), privacy: .public)")

        // 効果音は鳴らし始めるだけで待たない。台詞と少し重なってもよい（設計書 §5.7）
        sound.play(verdict == .accepted ? .correct : .retry)
        await say(phrase(for: verdict, reading: best?.reading))
        guard isCurrent(flow) else { return }

        if verdict == .accepted {
            await appTurn(flow)
        } else {
            setPhase(.waitingForChild)
        }
    }

    /// 「ちがうよ」。直前の聞き取りを無かったことにして、言い直してもらう。
    public func undoTapped() {
        guard canUndo, phase == .appSpeaking || phase == .waitingForChild else { return }
        _ = beginFlow()          // 進行中の返事を打ち切る
        speaker.stop()
        session.undoLast()
        heard = nil
        heardReading = nil
        lastVerdict = nil
        canUndo = false
        syncFromSession()
        setPhase(.waitingForChild)
    }

    /// 「おしまい」。あそんでいる間いつでも押せる。
    public func finishTapped() {
        switch phase {
        case .appSpeaking, .waitingForChild, .listening: break
        case .title, .unavailable, .finished: return
        }
        _ = beginFlow()
        speaker.stop()
        finish()
    }

    public func backToTitleTapped() {
        _ = beginFlow()
        speaker.stop()
        setPhase(.title)
    }

    // MARK: - 流れ

    /// アプリの番。続きの言葉を言う。思いつかなければ「まいった！」、辞書を使い切っていたら終わる。
    private func appTurn(_ flow: Int) async {
        let move = session.appTurn(using: &random)
        AppLog.play.debug("アプリの番: \(String(describing: move), privacy: .public)")
        switch move {
        case .reply(let word):
            syncFromSession()
            await say(Phrases.appWord(word.reading))
        case .giveUp(let word):
            await say(Phrases.giveUp)
            guard isCurrent(flow) else { return }
            syncFromSession()
            await say(Phrases.appWord(word.reading))
        case .outOfWords:
            await say(Phrases.outOfWords)
            guard isCurrent(flow) else { return }
            finish()
            return
        }
        guard isCurrent(flow) else { return }
        setPhase(.waitingForChild)
    }

    /// おわりに入る道（「おしまい」・辞書切れ・辞書が空）は、すべてここを通す。記録を見落とさないため
    private func finish() {
        canUndo = false
        records.submit(chainCount)
        isNewRecord = chainCount > 0 && chainCount > bestAtStart
        bestRecord = records.best
        if isNewRecord {
            sound.play(.newRecord)
        }
        setPhase(.finished)
    }

    private func say(_ text: String) async {
        setPhase(.appSpeaking)
        await speaker.speak(text)
    }

    /// 判定への反応。聞き取った読みを頭に付けて言い返し、子供の言葉を受けてから続ける（M1.5）。
    /// 漢字で返った認識結果（「車」）ではなく、ひらがなの読み（「くるま」）を使う
    private func phrase(for verdict: Verdict, reading: String?) -> String {
        let reaction: String
        switch verdict {
        case .unreadable: return Phrases.askAgain
        case .accepted:
            // accepted は読みがあるときだけ出る。万一無いときは、空文字を話して待たせないよう M1 の言い方に戻す
            return reading.map(Phrases.accepted) ?? Phrases.countedUp(session.chainCount)
        case .wrongHead(let expected): reaction = Phrases.wrongHead(expected)
        case .endsWithN: reaction = Phrases.endsWithN
        case .alreadyUsed: reaction = Phrases.alreadyUsed
        }
        // 長い読みは言い返さない。後ろの話し声などが混ざった長い読みを言い返すと、その間マイクを押せないため（#16-1）
        guard let reading, reading.count <= Phrases.readingLimit else { return reaction }
        return Phrases.echoed(reading, reaction)
    }

    private func beginFlow() -> Int {
        listenTask?.cancel()
        listenTask = nil
        generation += 1
        return generation
    }

    private func isCurrent(_ flow: Int) -> Bool {
        flow == generation
    }

    private func setPhase(_ newPhase: Phase) {
        guard phase != newPhase else { return }
        AppLog.play.debug("状態: \(String(describing: self.phase), privacy: .public) → \(String(describing: newPhase), privacy: .public)")
        phase = newPhase
    }

    /// 画面に出す値を、あそびの状態から写す
    private func syncFromSession() {
        appWord = session.lastAppWord
        headLabel = session.heads.first ?? ""
        chainCount = session.chainCount
        recentChain = Array(session.chain.suffix(3))
        chain = session.chain
        stats = session.stats
    }
}

/// 乱数の実体を包む。テストでは種を固定した乱数を、本番では OS の乱数を渡す。
private struct AnyRandom: RandomNumberGenerator {
    var base: any RandomNumberGenerator

    mutating func next() -> UInt64 {
        base.next()
    }
}
