import Foundation

/// An app-tracked call record for the Calls screen recent calls list.
/// Tracks calls initiated from within the app and calls detected by CXCallObserver.
/// Note: iOS does not expose the system call log to third-party apps.
struct RecentCall: Codable, Identifiable {
    let id: UUID
    var contactName: String
    var phoneNumber: String
    let date: Date
    var isOutgoing: Bool
    /// Duration in seconds. Nil if missed or unknown.
    var duration: TimeInterval?

    init(
        id: UUID = UUID(),
        contactName: String,
        phoneNumber: String,
        date: Date = Date(),
        isOutgoing: Bool,
        duration: TimeInterval? = nil
    ) {
        self.id = id
        self.contactName = contactName
        self.phoneNumber = phoneNumber
        self.date = date
        self.isOutgoing = isOutgoing
        self.duration = duration
    }
}
