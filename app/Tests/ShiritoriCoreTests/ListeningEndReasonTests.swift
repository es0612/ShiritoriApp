import Foundation
import Testing
@testable import ShiritoriCore

/// 聞き取りが終わった理由の記録。後から H2（言いかけで切れる）を数えるので、
/// 「誰が録音を止めたか（理由）」と「そのあと何が起きたか（終わり方）」を別の項目で残す（#16-4）。
/// エラーで終わったときは、エラーのドメインとコードも残す（#19 (a)）。
@Suite struct ListeningEndReasonTests {
    @Test func cancelledBeforeAnything() {
        // 「おしまい」などで流れを打ち切ると、何の出来事も無いまま終わる
        let reason = ListeningEndReason()
        #expect(reason.text == "理由=なし 終わり方=中断")
        #expect(!reason.gotFinal)
    }

    @Test func finalWithoutDetector() {
        var reason = ListeningEndReason()
        reason.finalArrived()
        #expect(reason.text == "理由=なし 終わり方=最終結果")
        #expect(reason.gotFinal)
    }

    @Test func finalAfterSilence() {
        var reason = ListeningEndReason()
        reason.detectorFinished(.silence)
        reason.finalArrived()
        #expect(reason.text == "理由=話し終わり 終わり方=最終結果")
        #expect(reason.gotFinal)
    }

    @Test func silenceThenCancelled() {
        var reason = ListeningEndReason()
        reason.detectorFinished(.silence)
        #expect(reason.text == "理由=話し終わり 終わり方=中断")
        #expect(!reason.gotFinal)
    }

    @Test func errorAlone_hasCode() {
        var reason = ListeningEndReason()
        reason.failed(ListeningFailure(domain: "kLSRErrorDomain", code: 201))
        #expect(reason.text == "理由=なし 終わり方=エラー エラー=kLSRErrorDomain/201")
    }

    @Test func errorAfterSilence_keepsStopperAndCode() {
        var reason = ListeningEndReason()
        reason.detectorFinished(.silence)
        reason.failed(ListeningFailure(domain: "kAFAssistantErrorDomain", code: 1110))
        #expect(reason.text == "理由=話し終わり 終わり方=エラー エラー=kAFAssistantErrorDomain/1110")
        #expect(!reason.gotFinal)
    }

    @Test func timeoutAfterMaximum_isTwoFields() {
        var reason = ListeningEndReason()
        reason.detectorFinished(.maximum)
        reason.timedOut()
        #expect(reason.text == "理由=最長 終わり方=打ち切り")
        #expect(!reason.gotFinal)
    }

    @Test func timeoutAfterSilence_isTwoFields() {
        var reason = ListeningEndReason()
        reason.detectorFinished(.silence)
        reason.timedOut()
        #expect(reason.text == "理由=話し終わり 終わり方=打ち切り")
    }

    @Test func failure_fromNSError_hasDomainAndCode() {
        let failure = ListeningFailure(NSError(domain: "kAFAssistantErrorDomain", code: 1110))
        #expect(failure == ListeningFailure(domain: "kAFAssistantErrorDomain", code: 1110))
        #expect(failure.text == "kAFAssistantErrorDomain/1110")
    }

    @Test func failure_fromSwiftError_hasDomainAndCode() {
        // 認識器以外（自前の型）のエラーが来ても、落ちずに記録できる
        enum SampleError: Error { case first, second }
        let failure = ListeningFailure(SampleError.second)
        #expect(!failure.domain.isEmpty)
        #expect(failure.code == 1)
    }

    // MARK: - 設定のせいのエラー（#19 (c)）

    @Test func setupProblem_siriAndDictationOff_isDictationOff() {
        #expect(ListeningFailure(domain: "kLSRErrorDomain", code: 201).setupProblem == .dictationOff)
    }

    @Test func setupProblem_assetsNotInstalled_isLanguageMissing() {
        #expect(ListeningFailure(domain: "kLSRErrorDomain", code: 102).setupProblem == .languageMissing)
    }

    /// 「何も聞こえなかった」やほかのエラーは、今までどおり「きこえなかった」に数える（#19 (b) は未決定）
    @Test func setupProblem_otherErrors_isNil() {
        #expect(ListeningFailure(domain: "kAFAssistantErrorDomain", code: 1110).setupProblem == nil)
        #expect(ListeningFailure(domain: "kAFAssistantErrorDomain", code: 1107).setupProblem == nil)
        #expect(ListeningFailure(domain: "kLSRErrorDomain", code: 301).setupProblem == nil)
        // 同じ番号でも、別のドメインなら設定の問題とは限らない
        #expect(ListeningFailure(domain: "kAFAssistantErrorDomain", code: 201).setupProblem == nil)
        #expect(ListeningFailure(domain: "kAFAssistantErrorDomain", code: 102).setupProblem == nil)
    }

    /// 何か聞こえていたら、201 でもその候補を使う。何も無いときだけ親向けの画面に回す
    @Test func setupProblem_whenSomethingWasHeard_isNil() {
        let failure = ListeningFailure(domain: "kLSRErrorDomain", code: 201)
        #expect(failure.setupProblem(heard: ["ごりら"]) == nil)
        #expect(failure.setupProblem(heard: []) == .dictationOff)
    }
}
