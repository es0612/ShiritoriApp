import Foundation

/// 最高記録（1 回のあそびで続いた回数の最大）を端末に残す（設計書 §6 `Records`）。
///
/// 保存するのは整数 1 つなので `UserDefaults` を使う。保存先は外から渡し、テストでは専用の場所を使う（CLAUDE.md §5）。
/// 記録は増えるだけ。前より少なくても何も変えない（子供が損をしない。設計書 §2）
@MainActor
public final class BestRecordStore {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults, key: String = "bestChainCount") {
        self.defaults = defaults
        self.key = key
    }

    /// まだ記録が無いときは 0
    public var best: Int {
        defaults.integer(forKey: key)
    }

    /// 1 回のあそびの回数を渡す。前の記録を超えたときだけ保存して true を返す。
    /// 0 回は記録にしない。同じ回数は更新ではない
    @discardableResult
    public func submit(_ count: Int) -> Bool {
        guard count > 0, count > best else { return false }
        defaults.set(count, forKey: key)
        return true
    }
}
