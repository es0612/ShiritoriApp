import Foundation
import Testing
@testable import ShiritoriCore

/// 最高記録の保存（設計書 §6 `Records`）。テストごとに専用の保存先を使い、終わりに消す
@MainActor
@Suite struct BestRecordStoreTests {
    private let suiteName = "BestRecordStoreTests.\(UUID().uuidString)"
    private let defaults: UserDefaults

    init() {
        defaults = UserDefaults(suiteName: suiteName)!
    }

    private func cleanUp() {
        defaults.removePersistentDomain(forName: suiteName)
    }

    @Test func best_isZeroWhenNothingSaved() {
        defer { cleanUp() }
        #expect(BestRecordStore(defaults: defaults).best == 0)
    }

    @Test func submit_higherCount_isNewRecordAndSaved() {
        defer { cleanUp() }
        let store = BestRecordStore(defaults: defaults)
        #expect(store.submit(3))
        #expect(store.best == 3)
    }

    @Test func submit_sameCount_isNotNewRecord() {
        defer { cleanUp() }
        let store = BestRecordStore(defaults: defaults)
        store.submit(3)
        #expect(!store.submit(3))
        #expect(store.best == 3)
    }

    @Test func submit_lowerCount_keepsBest() {
        defer { cleanUp() }
        let store = BestRecordStore(defaults: defaults)
        store.submit(5)
        #expect(!store.submit(2))
        #expect(store.best == 5)
    }

    @Test func submit_zero_isNotNewRecord() {
        defer { cleanUp() }
        let store = BestRecordStore(defaults: defaults)
        #expect(!store.submit(0))
        #expect(store.best == 0)
    }

    /// アプリを起動し直しても残る（同じ保存先を別のインスタンスで読む）
    @Test func best_survivesNewStoreInstance() {
        defer { cleanUp() }
        BestRecordStore(defaults: defaults).submit(4)
        #expect(BestRecordStore(defaults: defaults).best == 4)
    }
}
