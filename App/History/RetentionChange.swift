import Foundation

struct RetentionChange: Equatable {
    let current: Int
    let proposed: Int
    let count: Int

    enum Decision: Equatable {
        case apply(Int)
        case confirm(RetentionChange)
    }

    static func decide(from current: Int, to proposed: Int, expiring count: Int) -> Decision {
        guard proposed < current, count > 0 else { return .apply(proposed) }
        return .confirm(RetentionChange(current: current, proposed: proposed, count: count))
    }

    var title: String {
        let captures = count == 1 ? "1 capture" : "\(count) captures"
        return "Delete \(captures) older than \(Self.days(proposed))?"
    }

    var message: String {
        "Keeping captures for \(Self.days(proposed)) instead of \(Self.days(current)) deletes "
            + (count == 1 ? "it" : "them") + " from History now. This can't be undone."
    }

    func resolve(confirmed: Bool) -> Int { confirmed ? proposed : current }

    static func days(_ value: Int) -> String { value == 1 ? "1 day" : "\(value) days" }
}
