import Contacts
import Foundation
import UIKit

/// Manages contact access, in-app favorites, recent call tracking, and call initiation.
///
/// Favorites and recent calls are persisted to the documents directory as JSON,
/// following the established atomic write pattern from RideRecordingService.
///
/// Note: iOS does not expose the system call log or system favorites to third-party apps.
/// This service maintains its own favorites list and tracks calls initiated from
/// within the app or detected by CXCallObserver.
@Observable
@MainActor
class ContactsService {
    // MARK: - Published State

    var favorites: [FavoriteContact] = []
    var recentCalls: [RecentCall] = []
    var hasContactsAccess: Bool = false

    // MARK: - Private

    private let store = CNContactStore()

    // MARK: - File Paths

    private var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    private var favoritesURL: URL {
        documentsDirectory.appendingPathComponent("favorite_contacts.json")
    }

    private var recentCallsURL: URL {
        documentsDirectory.appendingPathComponent("recent_calls.json")
    }

    // MARK: - Initialization

    init() {
        loadFavorites()
        loadRecentCalls()

        let status = CNContactStore.authorizationStatus(for: .contacts)
        hasContactsAccess = (status == .authorized)
    }

    // MARK: - Contact Access

    /// Requests contact access permission. Returns true if granted, false otherwise.
    func requestAccess() async -> Bool {
        do {
            let granted = try await store.requestAccess(for: .contacts)
            hasContactsAccess = granted
            return granted
        } catch {
            print("[ContactsService] requestAccess failed: \(error)")
            hasContactsAccess = false
            return false
        }
    }

    /// Fetches a single contact by identifier with name, phone numbers, and thumbnail.
    /// Returns nil if the contact cannot be found or access is denied.
    func fetchContact(identifier: String) -> CNContact? {
        let keys: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactThumbnailImageDataKey as CNKeyDescriptor,
        ]

        do {
            return try store.unifiedContact(withIdentifier: identifier, keysToFetch: keys)
        } catch {
            print("[ContactsService] fetchContact failed: \(error)")
            return nil
        }
    }

    // MARK: - Favorites Management

    /// Adds a CNContact to the favorites list.
    /// Extracts identifier, display name, and first phone number.
    func addFavorite(_ contact: CNContact) {
        let displayName = [contact.givenName, contact.familyName]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let phoneNumber = contact.phoneNumbers.first?.value.stringValue ?? ""

        let favorite = FavoriteContact(
            id: contact.identifier,
            displayName: displayName.isEmpty ? "Unknown" : displayName,
            phoneNumber: phoneNumber
        )

        // Prevent duplicates
        guard !favorites.contains(where: { $0.id == favorite.id }) else { return }

        favorites.append(favorite)
        saveFavorites()
    }

    /// Removes a favorite by its CNContact identifier.
    func removeFavorite(id: String) {
        favorites.removeAll { $0.id == id }
        saveFavorites()
    }

    // MARK: - Call Initiation

    /// Initiates a phone call via the telprompt: URL scheme.
    ///
    /// Uses `telprompt:` instead of `tel:` for a smoother iOS experience --
    /// telprompt: returns the user to the app after the call ends.
    /// Note: telprompt: is not officially documented by Apple but is widely used
    /// and accepted by the App Store.
    ///
    /// Important: This method does NOT create a RecentCall entry. The record is
    /// created only when CallObserverService detects the call has actually connected,
    /// via the `onOutgoingCallConnected` callback wired in NasqaRideApp.
    func initiateCall(phoneNumber: String, contactName: String = "", callObserver: CallObserverService) {
        let cleaned = phoneNumber.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
        guard !cleaned.isEmpty, let url = URL(string: "telprompt:\(cleaned)") else { return }

        // Tell CallObserverService about the pending call so it can notify us when connected
        callObserver.pendingOutgoingNumber = phoneNumber
        callObserver.pendingOutgoingName = contactName

        UIApplication.shared.open(url)
        // NOTE: RecentCall is NOT created here. It will be created when
        // CallObserverService.onOutgoingCallConnected fires (call actually connected).
    }

    /// Creates a RecentCall record for an outgoing call that has actually connected.
    /// Called from the CallObserverService.onOutgoingCallConnected callback.
    func recordOutgoingCall(phoneNumber: String, contactName: String) {
        let call = RecentCall(
            contactName: contactName,
            phoneNumber: phoneNumber,
            isOutgoing: true
        )
        recentCalls.insert(call, at: 0)
        saveRecentCalls()
    }

    /// Records an incoming call detected by CXCallObserver.
    func recordIncomingCall(contactName: String, phoneNumber: String) {
        let call = RecentCall(
            contactName: contactName,
            phoneNumber: phoneNumber,
            isOutgoing: false
        )
        recentCalls.insert(call, at: 0)
        saveRecentCalls()
    }

    // MARK: - Private Persistence

    private func loadFavorites() {
        guard let data = try? Data(contentsOf: favoritesURL),
              let decoded = try? JSONDecoder().decode([FavoriteContact].self, from: data)
        else { return }
        favorites = decoded
    }

    private func saveFavorites() {
        do {
            let data = try JSONEncoder().encode(favorites)
            try data.write(to: favoritesURL, options: .atomic)
        } catch {
            print("[ContactsService] saveFavorites failed: \(error)")
        }
    }

    private func loadRecentCalls() {
        guard let data = try? Data(contentsOf: recentCallsURL),
              let decoded = try? JSONDecoder().decode([RecentCall].self, from: data)
        else { return }
        recentCalls = decoded
    }

    private func saveRecentCalls() {
        do {
            let data = try JSONEncoder().encode(recentCalls)
            try data.write(to: recentCallsURL, options: .atomic)
        } catch {
            print("[ContactsService] saveRecentCalls failed: \(error)")
        }
    }
}
