import Foundation

/// UI tests (and the "start fresh" launch) pass -reset-money or -reset-budget
/// so every store clears its saved data before the first screen appears.
enum ResetFlag {
    static var isSet: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("-reset-money") || arguments.contains("-reset-budget")
    }
}
