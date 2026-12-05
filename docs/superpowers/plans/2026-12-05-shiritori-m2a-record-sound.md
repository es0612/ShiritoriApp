# M2a 最高記録・効果音・紙吹雪 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 最高記録を端末に残してタイトルに出し、正解・言い直し・記録更新の効果音と、記録更新の紙吹雪を足す。

**Architecture:** 記録は `Records/BestRecordStore`（`UserDefaults` を外から渡す）、効果音は `SoundPlaying` プロトコル越しに ViewModel から鳴らす（テストでは偽物）。本物の効果音は音源ファイルを持たず、`AVAudioEngine` でその場で作る短い音にする。紙吹雪の配置は純粋な関数で決め、画面はそれを描くだけにする。

**Tech Stack:** Swift 6 / SwiftUI / Swift Testing / `@Observable` / `UserDefaults` / `AVAudioEngine`

**Spec:** `docs/superpowers/specs/2026-11-23-shiritori-v1-redesign-design.md`（§5.1 タイトル、§5.2-6、§5.7、§6 `Records`、§8 M2、§11）

## M2 の分け方（この計画の範囲）

設計書 §8 の M2 は「最高記録、紙吹雪、効果音、辞書800語、見た目」。人の承認が要る 2 つは別の計画にする。

| 計画 | 中身 | 人の判断 |
|---|---|---|
| **M2a（この計画）** | 最高記録、効果音 3 種、紙吹雪 | なし（実機で音と動きを確かめるだけ） |
| M2b | 辞書 800 語 | 語の一覧をオーナーが承認（確認ページ） |
| M2c | 見た目（色・書体・余白、おわりの表示）＋ #16 の 1〜3 | 見た目の案をオーナーが承認（確認ページ） |

M2a の見た目は今の文字とボタンのまま足す。色や配置の作り込みは M2c で行う。

## 決めておいたこと（取り消せる判断。設計書 §11 で実装者に任されている範囲）

- **記録の単位**: 1 回のあそびの `chainCount`。0 回は記録にしない。同じ回数は更新ではない。初めて 1 回以上で終わったときは更新とみなす（紙吹雪あり）。
- **記録を見る時点**: おわり（`.finished`）に入るすべての道（「おしまい」・辞書切れ・辞書が空）。
- **効果音の鳴らし方**: 音源ファイルを持たず、正弦波の短い音をその場で作る（権利の確認が要らず、リポに音声ファイルを足さない）。正解は上がる 2 音、言い直しはやわらかい 1 音、記録更新は上がる 3 音。長さはどれも 0.5 秒以内。
- **鳴らす場面**: 正解 = `accepted`。言い直し = `unreadable`・`wrongHead`・`endsWithN`・`alreadyUsed`。記録更新 = おわりで更新したとき。「聞き取りを始められなかった」（子供のせいではない）と「ちがうよ」では鳴らさない。
- **鳴らす順**: 効果音を鳴らし始めてから、待たずに台詞を言う（`play` は待たない）。音と声が少し重なってもよい。
- **消音スイッチ**: 声と同じオーディオセッション（`.playAndRecord`）で鳴らすので、消音中も鳴る（§5.7 の「声は出す」に合わせる）。
- **紙吹雪**: 記録更新のときだけ、おわりの表示に重ねる。「視差効果を減らす」（Reduce Motion）が オン のときは動かさず、止まった紙を散らすだけにする。
- **おわりの表示の文言**: 記録更新のとき「さいこう きろく！」を足す。タイトルは最高記録が 1 以上のとき「さいこう ○かい」を出す（§5.1）。

## Global Constraints

- 表示する文字はすべてひらがな（§5.1）。
- ViewModel で `DispatchQueue.asyncAfter` と `Timer` を使わない。時間や OS に依存するものはプロトコル越しに初期化で渡す（CLAUDE.md §3.2.1、設計書 §6）。
- 依存パッケージは追加しない（§6）。
- 最高記録は `UserDefaults`。保存先は外から渡し、テストでは `UserDefaults(suiteName:)` の専用の場所を使う（CLAUDE.md §5）。
- `UserDefaults` は必須理由 API。`PrivacyInfo.xcprivacy` に `CA92.1` を足し、Release の `.app` に入っていることを確かめる（CLAUDE.md §7）。
- `#Preview` は `#if DEBUG` で囲む。配信の前に Release のビルドを通す（CLAUDE.md §7）。
- アクセシビリティラベルを付ける（CLAUDE.md §3.2.5）。
- 子供が損をする仕組みを入れない（§2 アンチゴール）。記録は増えるだけで、減ったことを責めない。

## Review Focus

1. **2 回目以降のあそび**: 1 回目で記録を更新したあと「もういっかい」で始め、記録に届かずに終えたとき、更新の表示（紙吹雪・「さいこう きろく！」）が残っていてはいけない。3 回目で超えたら、また出る（Task 3 の `record_secondRoundBelowBest_isNotNewRecord`）。
2. **0 回で「おしまい」**: 何も言わずに終えても、記録 0 は保存せず、タイトルに「さいこう 0かい」を出さない（Task 1・Task 3）。
3. **同じ回数**: 前の記録と同じ回数で終えたら、更新ではない（Task 1 の `submit_sameCount_isNotNewRecord`）。
4. **辞書切れで終わる**: 「ことばが なくなっちゃった！」でおわりになったときも、記録を見て保存する（Task 3 の `record_outOfWords_savesRecord`）。
5. **アプリを入れ直さずに起動し直す**: 別の `BestRecordStore`（同じ保存先）で読んでも記録が残っている（Task 1 の `best_survivesNewStoreInstance`）。

---

### Task 1: 最高記録の保存（`Records`）

**Files:**
- Create: `app/Sources/ShiritoriCore/Records/BestRecordStore.swift`
- Test: `app/Tests/ShiritoriCoreTests/BestRecordStoreTests.swift`
- Modify: `app/ShiritoriApp/PrivacyInfo.xcprivacy`（UserDefaults `CA92.1` を足す）

**Interfaces:**
- Produces: `@MainActor public final class BestRecordStore { public init(defaults: UserDefaults, key: String = "bestChainCount"); public var best: Int { get }; @discardableResult public func submit(_ count: Int) -> Bool }`。`submit` は `count > best` かつ `count > 0` のときだけ保存して `true` を返す。

- [ ] **Step 1: 失敗するテストを書く**

各テストは `UserDefaults(suiteName: "BestRecordStoreTests.\(UUID())")!` を使い、終わりに `removePersistentDomain(forName:)` で消す。

```swift
@Test func best_isZeroWhenNothingSaved()            // #expect(store.best == 0)
@Test func submit_higherCount_isNewRecordAndSaved()  // submit(3) == true; best == 3
@Test func submit_sameCount_isNotNewRecord()         // submit(3); submit(3) == false; best == 3
@Test func submit_lowerCount_keepsBest()             // submit(5); submit(2) == false; best == 5
@Test func submit_zero_isNotNewRecord()              // submit(0) == false; best == 0
@Test func best_survivesNewStoreInstance()           // submit(4) → 同じ defaults の新しい store の best == 4
```

- [ ] **Step 2: 走らせて落ちることを確かめる**

Run: `cd app && swift test --filter BestRecordStoreTests`
Expected: FAIL（`BestRecordStore` が無い）

- [ ] **Step 3: `BestRecordStore` を実装する**

- [ ] **Step 4: 走らせて通ることを確かめる**

Run: `cd app && swift test`
Expected: すべて PASS

- [ ] **Step 5: `PrivacyInfo.xcprivacy` に UserDefaults を足す**

`NSPrivacyAccessedAPITypes` に `NSPrivacyAccessedAPICategoryUserDefaults` / `CA92.1` の項目を足す。
Run: `plutil -lint app/ShiritoriApp/PrivacyInfo.xcprivacy && grep -c CA92.1 app/ShiritoriApp/PrivacyInfo.xcprivacy`
Expected: `OK` と `1`

- [ ] **Step 6: コミット**

```bash
git add app/Sources/ShiritoriCore/Records/BestRecordStore.swift app/Tests/ShiritoriCoreTests/BestRecordStoreTests.swift app/ShiritoriApp/PrivacyInfo.xcprivacy
git commit -m "feat: 最高記録を UserDefaults に残す（M2a）"
```

### Task 2: 効果音を鳴らす口（正解・言い直し）

**Files:**
- Create: `app/Sources/ShiritoriCore/Sound/SoundPlaying.swift`
- Modify: `app/Sources/ShiritoriCore/Play/PlayViewModel.swift`（init に `sound:` を足し、判定のあとに鳴らす）
- Modify: `app/Sources/ShiritoriCore/Play/PreviewSupport.swift`、`app/Sources/ShiritoriCore/Play/RootView.swift`（当面は `SilentSoundPlayer()` を渡す。本物は Task 4）
- Modify: `app/Tests/ShiritoriCoreTests/Support/Fakes.swift`（`FakeSoundPlayer`）
- Test: `app/Tests/ShiritoriCoreTests/PlayViewModelTests.swift`

**Interfaces:**
- Produces: `public enum SoundEffect: Sendable, Equatable { case correct, retry, newRecord }`、`@MainActor public protocol SoundPlaying: AnyObject { func play(_ effect: SoundEffect) }`（鳴らし始めたらすぐ戻る）、`@MainActor public final class SilentSoundPlayer: SoundPlaying`（何もしない）。
- Produces: `PlayViewModel.init(bank:listener:speaker:sound:records:randomSource:)` の `sound: any SoundPlaying`。`records:` は Task 3 で足す。
- テスト用: `FakeSoundPlayer`（`private(set) var played: [SoundEffect]`）。

- [ ] **Step 1: 失敗するテストを書く**

```swift
@Test func sound_accepted_playsCorrect()          // 正しい言葉 → sound.played == [.correct]
@Test func sound_wrongHead_playsRetry()           // 頭の文字ちがい → [.retry]
@Test func sound_unreadable_playsRetry()          // 候補が空 → [.retry]
@Test func sound_listenFailure_playsNothing()     // listen が throw → []
@Test func sound_undo_playsNothing()              // accepted のあと「ちがうよ」→ [.correct] のまま
```

- [ ] **Step 2: 走らせて落ちることを確かめる**

Run: `cd app && swift test --filter PlayViewModelTests`
Expected: FAIL（`FakeSoundPlayer`・`sound:` が無い）

- [ ] **Step 3: `SoundEffect`・`SoundPlaying`・`SilentSoundPlayer` を作り、`micTapped()` の判定の直後（`say` の前）で `sound.play` を呼ぶ**

判定から効果音への対応は「決めておいたこと」の表のとおり。

- [ ] **Step 4: 走らせて通ることを確かめる**

Run: `cd app && swift test`
Expected: すべて PASS

- [ ] **Step 5: コミット**

```bash
git add app/Sources/ShiritoriCore/Sound/SoundPlaying.swift app/Sources/ShiritoriCore/Play/PlayViewModel.swift app/Sources/ShiritoriCore/Play/PreviewSupport.swift app/Sources/ShiritoriCore/Play/RootView.swift app/Tests/ShiritoriCoreTests/Support/Fakes.swift app/Tests/ShiritoriCoreTests/PlayViewModelTests.swift
git commit -m "feat: 判定のあとに正解・言い直しの効果音を鳴らす口を足す（M2a）"
```

### Task 3: おわりで記録を見る・タイトルに出す

**Files:**
- Modify: `app/Sources/ShiritoriCore/Play/PlayViewModel.swift`
- Modify: `app/Sources/ShiritoriCore/Play/Phrases.swift`
- Modify: `app/Sources/ShiritoriCore/Play/TitleView.swift`、`app/Sources/ShiritoriCore/Play/FinishOverlay.swift`（文言だけ。紙吹雪は Task 5）
- Modify: `PreviewSupport.swift`、`RootView.swift`（`records:` を渡す。本番は `UserDefaults.standard`）
- Test: `app/Tests/ShiritoriCoreTests/PlayViewModelTests.swift`、`app/Tests/ShiritoriCoreTests/PhrasesTests.swift`

**Interfaces:**
- Consumes: `BestRecordStore`（Task 1）、`SoundPlaying`（Task 2）
- Produces: `PlayViewModel` に `public private(set) var bestRecord: Int`（init で `records.best` を読む）と `public private(set) var isNewRecord: Bool`。init に `records: BestRecordStore`。おわりに入る道はすべて 1 つの `private func finish()` を通す（`canUndo = false`、`isNewRecord = records.submit(chainCount)`、`bestRecord = records.best`、更新なら `sound.play(.newRecord)`、`setPhase(.finished)`）。`startTapped()` で `isNewRecord = false`。
- Produces: `Phrases.best(_ count: Int) -> String`（`"さいこう \(count)かい"`）、`Phrases.newRecord`（`"さいこう きろく！"`）。

- [ ] **Step 1: 失敗するテストを書く**

PlayViewModelTests の組み立て関数に、テストごとの専用の `UserDefaults(suiteName:)` で作った `BestRecordStore` を渡す。

```swift
@Test func record_firstFinishWithChain_isNewRecord()      // 1 語正解して「おしまい」→ isNewRecord, bestRecord == 1, sound.played.last == .newRecord
@Test func record_finishWithZero_isNotNewRecord()          // すぐ「おしまい」→ !isNewRecord, bestRecord == 0, played に .newRecord なし
@Test func record_secondRoundBelowBest_isNotNewRecord()    // 1 回目 2 語で更新 →「もういっかい」→ 1 語で「おしまい」→ !isNewRecord, bestRecord == 2 → 3 回目 3 語 → isNewRecord, bestRecord == 3
@Test func record_outOfWords_savesRecord()                 // 辞書を使い切って終わる → isNewRecord, records.best == chainCount
@Test func record_startTapped_clearsNewRecord()            // 更新のあと startTapped → isNewRecord == false
@Test func record_bestRecord_isReadAtInit()                 // 先に submit(7) した保存先で作る → bestRecord == 7
@Test func phrases_best_and_newRecord()                     // Phrases.best(5) == "さいこう 5かい"; Phrases.newRecord == "さいこう きろく！"
```

- [ ] **Step 2: 走らせて落ちることを確かめる**

Run: `cd app && swift test`
Expected: FAIL（`records:`・`bestRecord`・`isNewRecord`・`Phrases.best` が無い）

- [ ] **Step 3: ViewModel に `finish()` を作り、`finishTapped()`・`appTurn` の辞書切れ・`startTapped()` の辞書が空の 3 か所から呼ぶ。`Phrases` に 2 つ足す**

- [ ] **Step 4: タイトルに `bestRecord > 0` のとき `Phrases.best(bestRecord)` を、おわりの表示に `isNewRecord` のとき `Phrases.newRecord` を出す（アクセシビリティラベルも同じ文言）**

- [ ] **Step 5: 走らせて通ることを確かめる**

Run: `cd app && swift test`
Expected: すべて PASS

- [ ] **Step 6: コミット**

```bash
git add app/Sources/ShiritoriCore/Play app/Tests/ShiritoriCoreTests/PlayViewModelTests.swift app/Tests/ShiritoriCoreTests/PhrasesTests.swift
git commit -m "feat: おわりで最高記録を見て、タイトルに「さいこう ○かい」を出す（M2a）"
```

### Task 4: 本物の効果音（音源なしで作る短い音）

**Files:**
- Create: `app/Sources/ShiritoriCore/Sound/ToneSynth.swift`（純粋な関数。macOS の `swift test` で回る）
- Create: `app/Sources/ShiritoriCore/Sound/ToneSoundPlayer.swift`（`#if os(iOS)`、`AVAudioEngine` + `AVAudioPlayerNode`）
- Modify: `app/Sources/ShiritoriCore/Play/RootView.swift`（iOS では `ToneSoundPlayer()` を渡す）
- Test: `app/Tests/ShiritoriCoreTests/ToneSynthTests.swift`

**Interfaces:**
- Consumes: `SoundEffect`（Task 2）
- Produces: `public struct Tone: Equatable, Sendable { let frequency: Double; let duration: Double }`、`public enum ToneSynth { static func tones(for effect: SoundEffect) -> [Tone]; static func samples(for tones: [Tone], sampleRate: Double) -> [Float] }`。音の高さ: 正解 = C6(1046.5)→E6(1318.5) 各 0.12 秒、言い直し = G5(784.0) 0.18 秒、記録更新 = C6→E6→G6(1568.0) 各 0.12 秒。各音の終わり 10ms は音量を 0 へ下げる（プツッという音を防ぐ）。音量の最大は 0.3。

- [ ] **Step 1: 失敗するテストを書く**

```swift
@Test func tones_eachEffectIsShort()           // 3 種とも tones の duration の合計 <= 0.5
@Test func tones_newRecordRises()               // newRecord の frequency が単調に上がる
@Test func samples_lengthMatchesDuration()      // samples(for: [Tone(frequency: 440, duration: 0.1)], sampleRate: 44100).count == 4410
@Test func samples_staysWithinVolume()          // すべての標本の絶対値 <= 0.3
@Test func samples_endsSilent()                 // 各音の最後の標本の絶対値 < 0.01
```

- [ ] **Step 2: 走らせて落ちることを確かめる**

Run: `cd app && swift test --filter ToneSynthTests`
Expected: FAIL（`ToneSynth` が無い）

- [ ] **Step 3: `ToneSynth` を実装する**

- [ ] **Step 4: 走らせて通ることを確かめる**

Run: `cd app && swift test`
Expected: すべて PASS

- [ ] **Step 5: `ToneSoundPlayer` を書き、RootView で渡す**

3 種のバッファは初期化で作っておく。`play` は、エンジンが止まっていれば起動し、`scheduleBuffer` して `play()` するだけで待たない。オーディオセッションの設定は `SystemSpeaker` と同じ（`.playAndRecord`、`.defaultToSpeaker`）。失敗は `AppLog.play.error` に出して、あそびは止めない。ユニットテストは書かない（OS に依存するため。CLAUDE.md §7 の `validating`）。

- [ ] **Step 6: Release のビルドを通す**

Run: `xcodebuild -project app/ShiritoriApp.xcodeproj -scheme ShiritoriApp -configuration Release -destination 'generic/platform=iOS' build CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E 'error:|BUILD'`
Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 7: コミット**

```bash
git add app/Sources/ShiritoriCore/Sound app/Sources/ShiritoriCore/Play/RootView.swift app/Tests/ShiritoriCoreTests/ToneSynthTests.swift
git commit -m "feat: 効果音を音源なしで作って鳴らす（M2a）"
```

### Task 5: 紙吹雪

**Files:**
- Create: `app/Sources/ShiritoriCore/Play/Confetti.swift`（`ConfettiLayout`：純粋な関数。`ConfettiView`：描くだけ）
- Modify: `app/Sources/ShiritoriCore/Play/FinishOverlay.swift`（`isNewRecord` のとき重ねる）
- Test: `app/Tests/ShiritoriCoreTests/ConfettiLayoutTests.swift`

**Interfaces:**
- Consumes: `PlayViewModel.isNewRecord`（Task 3）
- Produces: `struct ConfettiPiece: Equatable { let x: Double; let delay: Double; let speed: Double; let colorIndex: Int; let rotation: Double }`、`enum ConfettiLayout { static func pieces<R: RandomNumberGenerator>(count: Int, colorCount: Int, using rng: inout R) -> [ConfettiPiece] }`。`x` は 0...1（横の位置の割合）、`delay` は 0...0.8 秒、`speed` は 0.6...1.2（画面の高さ／秒）。

- [ ] **Step 1: 失敗するテストを書く**（`SeededGenerator` を使う）

```swift
@Test func pieces_countMatches()              // count: 60 → 60 個
@Test func pieces_staysInRanges()             // x・delay・speed・colorIndex が上の範囲に収まる
@Test func pieces_sameSeedSameLayout()        // 同じ種なら同じ並び
```

- [ ] **Step 2: 走らせて落ちることを確かめる**

Run: `cd app && swift test --filter ConfettiLayoutTests`
Expected: FAIL

- [ ] **Step 3: `ConfettiLayout` を実装し、`ConfettiView` を `TimelineView(.animation)` + `Canvas` で描く**

`@Environment(\.accessibilityReduceMotion)` が `true` のときは、時間で動かさず、紙を画面の上半分に止めて描く。`ConfettiView` は `.accessibilityHidden(true)`（文言の「さいこう きろく！」が意味を伝える）。`#Preview` は `#if DEBUG` で囲む。

- [ ] **Step 4: 走らせて通ることを確かめ、Release のビルドを通す**

Run: `cd app && swift test` → すべて PASS。Release のビルドは Task 4 Step 6 と同じ → `** BUILD SUCCEEDED **`

- [ ] **Step 5: コミットして PR を作る**

```bash
git add app/Sources/ShiritoriCore/Play/Confetti.swift app/Sources/ShiritoriCore/Play/FinishOverlay.swift app/Tests/ShiritoriCoreTests/ConfettiLayoutTests.swift
git commit -m "feat: 記録を更新したら紙吹雪を出す（M2a）"
```

PR 本文には `validating`（実機で確かめること）を書く: 3 種の効果音が聞こえるか・声と重なって聞きにくくないか・消音スイッチ オン でも鳴るか（耳で聞く項目＝オーナー）、紙吹雪が出るか・Reduce Motion で止まるか・アプリを入れ直さずに起動し直して「さいこう ○かい」が残るか（見た目＝Claude が `ios-device-check` で回す）。

## 実機での確認（マージの後）

`ios-device-check` スキルで、見た目の項目（タイトルの「さいこう ○かい」、紙吹雪、Reduce Motion）は Claude が回し、耳で聞く項目（3 種の効果音・消音スイッチ）だけをオーナーのチェック表 1 枚にまとめる。
