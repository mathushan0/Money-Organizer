import Foundation

/// One savings goal: what it is for, how much it costs, and what is already put aside.
struct SavingsGoal: Codable, Equatable {
    var name: String = ""
    var target: Decimal = 0
    var saved: Decimal = 0

    var remaining: Decimal { max(target - saved, 0) }

    var targetValue: Double { NSDecimalNumber(decimal: target).doubleValue }
    var savedValue: Double { NSDecimalNumber(decimal: saved).doubleValue }
    var remainingValue: Double { NSDecimalNumber(decimal: remaining).doubleValue }

    /// How far along the goal is, from 0 to 1.
    var progress: Double {
        guard targetValue > 0 else { return 0 }
        return min(max(savedValue / targetValue, 0), 1)
    }

    var progressPercent: Double { progress * 100 }

    /// Months needed at `monthly`, rounded up. `nil` when there is no goal or no monthly amount.
    /// Zero means the goal is already reached.
    func monthsToReach(monthly: Double) -> Int? {
        guard targetValue > 0 else { return nil }
        guard remainingValue > 0.005 else { return 0 }
        guard monthly > 0.005 else { return nil }
        return Int((remainingValue / monthly).rounded(.up))
    }

    /// What you would need to put away each month to get there in `months`.
    func monthlyNeeded(inMonths months: Int) -> Decimal? {
        guard months > 0, remainingValue > 0.005 else { return nil }
        return Decimal(remainingValue / Double(months))
    }
}
