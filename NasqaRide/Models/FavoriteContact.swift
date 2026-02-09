import Foundation

/// A user-favorited contact for quick-dial from the Calls screen.
/// Uses CNContact.identifier as the stable ID (persists across app launches).
/// Persisted to documents directory as JSON by ContactsService.
struct FavoriteContact: Codable, Identifiable {
    /// CNContact.identifier -- stable across app launches
    let id: String
    var displayName: String
    var phoneNumber: String
}
