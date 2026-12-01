# 記録用ビルド（#11 の H1・H2 判定の前準備）Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 次に遊ぶビルド（51 の見込み）で、聞き取りの終わり方・エラーの種類・何番目の候補を採ったかが、数えやすい形で端末に残るようにし、あわせてプライバシーマニフェストを入れる。

**Architecture:** 記録の中身は純粋な値型（`ListeningEndReason`・新しい `ListeningFailure`）と純粋な関数（`ReadingExtractor.best`）が作り、`OnDeviceSpeechListener` と `PlayViewModel` はそれをログに出すだけにする。振る舞い（数え方・台詞・聞き取りの数値）は変えない。マニフェストはアプリのフォルダに plist を 1 つ置く（ファイルシステム同期グループなので pbxproj は触らない）。

**Tech Stack:** Swift 6 / Swift Testing / Speech（`SFSpeechRecognizer`）/ `os.Logger` / Privacy manifest

**Spec:** issue 本文が仕様。#16 の 4・5、#19 の (a)、#20 の (a)。判断の記録は確認ページ https://claude.ai/artifact/Vdq4pbVbM8c6K5TNygSm8f（2026-12-01、3 問とも推奨を選択）。親の設計書は `docs/superpowers/specs/2026-11-23-shiritori-v1-redesign-design.md`。

## Global Constraints

- 振る舞いを変えない: 「きこえなかった」「きけなかった」の数え方、台詞、聞き取りの数値（話し終わり 1.2 秒・最長・最終結果待ち 1.5 秒・ヒント最大 100 語）はそのまま。#19 の (b)(c) はやらない。
- 記録のレベル: 「聞き取り終了」と「判定」は `notice` のまま（CLAUDE.md §4 の例外。#11 の判定後に `debug` へ戻す）。文字列は `privacy: .public`。子供の声そのものは記録しない。
- #16 の 1〜3・6〜8 はこの PR に入れない（M2 で扱う）。
- マニフェスト: `NSPrivacyTracking = false`、`NSPrivacyTrackingDomains` と `NSPrivacyCollectedDataTypes` は空の配列、`NSPrivacyAccessedAPITypes` は `NSPrivacyAccessedAPICategorySystemBootTime` / `35F9.1` の 1 件だけ（UserDefaults の CA92.1 は M2 で足す）。35F9.1 は Apple の `NSPrivacyAccessedAPIType` の文書で「アプリ内の出来事の経過時間を測る」理由と確認済み（2026-12-01）。
- テスト: `cd app && swift test`。ブランチ: `chore/log-build`（main 899abb3 から）。この計画書は Task 1 の前に単独でコミットする。
- コミットはパスを指定して stage する（`git add -A` を使わない）。push・PR は Task 4 だけ。マージは AskUserQuestion で許可を取ってから。

## Review Focus

設計（issue）が明示していないが、記録を読むときに踏みそうな場面。各行のテストは右のタスクに入れてある。

1. **話し終わりで止めた後にエラーが来た** → 「誰が止めたか」と「エラーの種類」が両方残る（`理由=話し終わり 終わり方=エラー エラー=kAFAssistantErrorDomain/1110`）。（Task 1: `errorAfterSilence_keepsStopperAndCode`）
2. **Swift の独自エラー（NSError でない）が渡った** → 落ちずに、ドメインとコードが文字列になる。（Task 1: `failure_fromSwiftError_hasDomainAndCode`）
3. **前方一致で数えると混ざる**（旧形式の「最長」と「最長→最終結果待ちの打ち切り」）→ 新形式は `理由=` と `終わり方=` が別の項目で、`終わり方=打ち切り` は `理由=最長` の行にも `理由=話し終わり` の行にも付く。（Task 1: `timeoutAfterMaximum_isTwoFields`・`timeoutAfterSilence_isTwoFields`）
4. **同じ文字列の候補が 2 つある**（`["車", "ごま", "ごま"]`）→ 採った順位は最初に当てはまった位置（2）。（Task 2: `best_rank_isPositionOfAdoptedCandidate`）
5. **マニフェストが .app に入っていない**（同期グループの除外設定など）→ Release の Archive の `.app` に `PrivacyInfo.xcprivacy` があり、`35F9.1` が読める。（Task 3 Step 3）

---

### Task 1: 聞き取りの終わり方を 2 項目に分け、エラーの種類を残す（#16-4・#19(a)）

**Files:**
- Create: `app/Sources/ShiritoriCore/Speech/ListeningFailure.swift`
- Modify: `app/Sources/ShiritoriCore/Speech/ListeningEndReason.swift`（全体）
- Modify: `app/Sources/ShiritoriCore/Speech/OnDeviceSpeechListener.swift:18-22, 76-83, 122-124, 143`
- Test: `app/Tests/ShiritoriCoreTests/ListeningEndReasonTests.swift`（書き換え）

**Interfaces:**
- Produces:
  - `public struct ListeningFailure: Sendable, Equatable { public let domain: String; public let code: Int; public init(domain: String, code: Int); public init(_ error: any Error); public var text: String }` — `text` は `"\(domain)/\(code)"`。`init(_:)` は `error as NSError` の `domain` と `code` を使う。
  - `ListeningEndReason` の API: `detectorFinished(_: EndOfSpeechDetector.FinishReason)`、`finalArrived()`、`failed(_ failure: ListeningFailure)`、`timedOut()`、`var gotFinal: Bool`、`var text: String`。
  - `text` の形式（固定）: `理由=<なし|話し終わり|最長> 終わり方=<中断|最終結果|エラー|打ち切り>`。エラーのときだけ末尾に ` エラー=<domain>/<code>`。

- [ ] **Step 1: テストを書き換える（Red）**

`ListeningEndReasonTests` を次の期待値に置き換える（旧形式のテストは消す）。

```swift
@Test func cancelledBeforeAnything() {
    #expect(ListeningEndReason().text == "理由=なし 終わり方=中断")
}
@Test func finalWithoutDetector() {
    var r = ListeningEndReason(); r.finalArrived()
    #expect(r.text == "理由=なし 終わり方=最終結果"); #expect(r.gotFinal)
}
@Test func finalAfterSilence() {
    var r = ListeningEndReason(); r.detectorFinished(.silence); r.finalArrived()
    #expect(r.text == "理由=話し終わり 終わり方=最終結果"); #expect(r.gotFinal)
}
@Test func silenceThenCancelled() {
    var r = ListeningEndReason(); r.detectorFinished(.silence)
    #expect(r.text == "理由=話し終わり 終わり方=中断"); #expect(!r.gotFinal)
}
@Test func errorAlone_hasCode() {
    var r = ListeningEndReason(); r.failed(ListeningFailure(domain: "kLSRErrorDomain", code: 201))
    #expect(r.text == "理由=なし 終わり方=エラー エラー=kLSRErrorDomain/201")
}
@Test func errorAfterSilence_keepsStopperAndCode() {
    var r = ListeningEndReason(); r.detectorFinished(.silence)
    r.failed(ListeningFailure(domain: "kAFAssistantErrorDomain", code: 1110))
    #expect(r.text == "理由=話し終わり 終わり方=エラー エラー=kAFAssistantErrorDomain/1110"); #expect(!r.gotFinal)
}
@Test func timeoutAfterMaximum_isTwoFields() {
    var r = ListeningEndReason(); r.detectorFinished(.maximum); r.timedOut()
    #expect(r.text == "理由=最長 終わり方=打ち切り"); #expect(!r.gotFinal)
}
@Test func timeoutAfterSilence_isTwoFields() {
    var r = ListeningEndReason(); r.detectorFinished(.silence); r.timedOut()
    #expect(r.text == "理由=話し終わり 終わり方=打ち切り")
}
@Test func failure_fromNSError_hasDomainAndCode() {
    let f = ListeningFailure(NSError(domain: "kAFAssistantErrorDomain", code: 1110))
    #expect(f == ListeningFailure(domain: "kAFAssistantErrorDomain", code: 1110))
    #expect(f.text == "kAFAssistantErrorDomain/1110")
}
@Test func failure_fromSwiftError_hasDomainAndCode() {
    // テスト内で enum SampleError: Error { case a, b } を定義し、.b を渡す
    let f = ListeningFailure(SampleError.b)
    #expect(!f.domain.isEmpty); #expect(f.code == 1)
}
```

テストファイルに `import Foundation` を足す（`NSError` のため）。

- [ ] **Step 2: 失敗を確かめる**

Run: `cd app && swift test --filter ListeningEndReasonTests`
Expected: コンパイルエラー（`ListeningFailure` が無い、`failed()` の引数が合わない）

- [ ] **Step 3: `ListeningFailure` を作り、`ListeningEndReason` を 2 項目（止めた理由・終わり方）の状態に作り直す**

止めた理由と終わり方を別々の値（列挙型でよい）で持ち、`text` はそこから組み立てる。`gotFinal` は「終わり方が最終結果」から求める。`detectorFinished` は `.silence` → 話し終わり、`.maximum` → 最長。型のコメントは、旧形式（「→」でつなぐ）をやめた理由（前方一致で数えると混ざる・#16-4）に書き換える。

- [ ] **Step 4: 聞き取り側をつなぐ**

`OnDeviceSpeechListener` の `Event.failed` を `failed(ListeningFailure)` にし、認識のコールバックで `if let error` から `ListeningFailure(error)` を流す。ループの `.failed(let failure)` で `endReason.failed(failure)`。終了のログは `聞き取り終了: \(endReason.text, privacy: .public) 候補=\(candidates, privacy: .public)`（`最終=` は `終わり方=最終結果` と重なるので外す）。コールバックの「何も聞こえなかった」のコメントは、「エラーの種類は記録に残す。数え方は #19 (b) を決めるまで変えない」に直す。

- [ ] **Step 5: テストが通ることを確かめる**

Run: `cd app && swift test`
Expected: 全件 PASS（`ListeningEndReasonTests` 10 件を含む）

- [ ] **Step 6: Commit**

```bash
git add app/Sources/ShiritoriCore/Speech/ListeningFailure.swift app/Sources/ShiritoriCore/Speech/ListeningEndReason.swift app/Sources/ShiritoriCore/Speech/OnDeviceSpeechListener.swift app/Tests/ShiritoriCoreTests/ListeningEndReasonTests.swift
git commit -m "feat: 聞き取りの終わり方を2項目に分け、エラーの種類を記録する（#16, #19）"
```

---

### Task 2: 採った候補の順位を `ReadingExtractor.best` が返す（#16-5）

**Files:**
- Modify: `app/Sources/ShiritoriCore/Speech/ReadingExtractor.swift:62-72`
- Modify: `app/Sources/ShiritoriCore/Play/PlayViewModel.swift:144-146`
- Test: `app/Tests/ShiritoriCoreTests/ReadingExtractorTests.swift`

**Interfaces:**
- Produces: `public static func best(from candidates: [String], heads: [String]) -> (heard: String, reading: String, rank: Int)?` — `rank` は `candidates` の中の 1 始まりの位置。

- [ ] **Step 1: テストを足す（Red）**

```swift
@Test func best_rank_firstCandidate_is1() {
    #expect(ReadingExtractor.best(from: ["ごま", "車"], heads: ["ご"])?.rank == 1)
}
@Test func best_rank_secondCandidateMatchingHead_is2() {
    #expect(ReadingExtractor.best(from: ["車", "ごま"], heads: ["ご"])?.rank == 2)
}
@Test func best_rank_fallbackSkipsUnreadable() {
    // 当てはまる候補が無く、読めない第1候補を飛ばした
    #expect(ReadingExtractor.best(from: ["ABC", "車"], heads: ["ご"])?.rank == 2)
}
@Test func best_rank_isPositionOfAdoptedCandidate() {
    #expect(ReadingExtractor.best(from: ["車", "ごま", "ごま"], heads: ["ご"])?.rank == 2)
}
```

- [ ] **Step 2: 失敗を確かめる**

Run: `cd app && swift test --filter ReadingExtractorTests`
Expected: コンパイルエラー（タプルに `rank` が無い）

- [ ] **Step 3: `best` に順位を持たせ、`PlayViewModel` はそれを使う**

`candidates.enumerated()` で位置を持ったまま読みを取る。`PlayViewModel` の `adopted` は `best.map { "\($0.rank)番目" } ?? "なし"` にし、`candidates.firstIndex(of:)` で探し直す行を消す。ログの文言（`採用=○番目`）は変えない。

- [ ] **Step 4: テストが通ることを確かめる**

Run: `cd app && swift test`
Expected: 全件 PASS

- [ ] **Step 5: Commit**

```bash
git add app/Sources/ShiritoriCore/Speech/ReadingExtractor.swift app/Sources/ShiritoriCore/Play/PlayViewModel.swift app/Tests/ShiritoriCoreTests/ReadingExtractorTests.swift
git commit -m "refactor: 採った候補の順位を ReadingExtractor.best が返し、テストで確かめる（#16）"
```

---

### Task 3: プライバシーマニフェストを足す（#20(a)）

**Files:**
- Create: `app/ShiritoriApp/PrivacyInfo.xcprivacy`

- [ ] **Step 1: plist を書く**

形はほかの 3 アプリ（例: `../HiraganaMatchingGame/app/HiraganaMatchingGame/PrivacyInfo.xcprivacy`）と同じ XML plist。中身は Global Constraints のマニフェストの行のとおり。書いたら `plutil -lint app/ShiritoriApp/PrivacyInfo.xcprivacy` が `OK`。

- [ ] **Step 2: Release の Archive を通す（CLAUDE.md §7）**

Run: `cd app && DD=$(mktemp -d) && xcodebuild archive -project ShiritoriApp.xcodeproj -scheme ShiritoriApp -configuration Release -destination 'generic/platform=iOS' -archivePath "$DD/a.xcarchive" CODE_SIGNING_ALLOWED=NO -quiet; echo "rc=$? DD=$DD"`
Expected: `rc=0`

- [ ] **Step 3: .app に入っていることを確かめる**

Run: `plutil -p "$DD"/a.xcarchive/Products/Applications/*.app/PrivacyInfo.xcprivacy`
Expected: `NSPrivacyAccessedAPICategorySystemBootTime` と `35F9.1`、`"NSPrivacyTracking" => false` が出る。ファイルが無ければ同期グループの除外設定（pbxproj の `membershipExceptions`）を確かめる。

- [ ] **Step 4: Commit**

```bash
git add app/ShiritoriApp/PrivacyInfo.xcprivacy
git commit -m "chore: プライバシーマニフェストを足し、起動からの経過時間の使い道（35F9.1）を申告する（#20）"
```

---

### Task 4: PR と、マージ後の受け入れ

- [ ] **Step 1: 差分を確かめる**

`git diff main --stat` で 9 ファイル（この計画書・Task 1: 4、Task 2: 3、Task 3: 1）だけ。`git diff main | cat -e` で、触っていない空行の行末スペースが消えていない。

- [ ] **Step 2: push と PR**

本文は「何を記録するようになったか（新しい書式の例 1 行ずつ）」「振る舞いは変えていない」「Archive と .app のマニフェストを確かめた結果」。issue は全部 `Refs`（#11・#16 は一部・#19 と #20 は実機・ASC で確かめてから手で閉じる）。

- [ ] **Step 3: マージ（AskUserQuestion で許可を取ってから。拒否されたら URL を渡して止める）**

- [ ] **Step 4: マージ後の確認（Claude）**

- ASC の TestFlight（Chrome、`apps/6748568832/testflight/ios`）で新しいビルドがグループ `shinya` に入ったかを読み、番号を書く。
- 開発用メールで、そのビルドの「processing」以外のメール（ITMS-91053 など）が来ていないかを読む。
- #11 にコメント: 新しいビルド番号、記録の新しい書式（`理由=` / `終わり方=` / `エラー=` / `採用=○番目`）、ログの取り方を `sudo log collect --device --start "<遊んだ日> 00:00:00" --output ~/Desktop/shiritori.logarchive` に直したこと（`--last 1h` だと数日前のプレイが入らない）。

- [ ] **Step 5: 遊んだ後（オーナー → Claude、次のセッション）**

ログを読み、H1 は `採用=` が 2 番目以降の回数、H2 は `終わり方=打ち切り` の回数と、`理由=話し終わり` の行で候補が言いかけに見える回数を数える。`エラー=` が 1110 以外なら #19 (b) を提案し直す。判定したら記録を `debug` に戻す（CLAUDE.md §4）。
