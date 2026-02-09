import Foundation
import UIKit

/// ViewModel for CallsView handling UI-specific state and permission flow.
///
/// Intentionally thin -- ContactsService holds the real contacts and call state.
/// This ViewModel exists for UI-specific concerns like contact picker presentation
/// and permission alert handling.
@Observable
@MainActor
class CallsViewModel {
    // MARK: - UI State

    /// Controls the CNContactPickerViewController presentation.
    var showingContactPicker: Bool = false

    /// Shows alert when contacts permission is denied.
    var showingPermissionAlert: Bool = false

    // MARK: - Actions

    /// Requests contacts access if not already granted.
    /// If denied after request, shows the permission alert with Settings redirect.
    func requestContactsAccessIfNeeded(contactsService: ContactsService) async {
        guard !contactsService.hasContactsAccess else { return }

        let granted = await contactsService.requestAccess()
        if !granted {
            showingPermissionAlert = true
        }
    }

    /// Opens the app's Settings page so the user can grant contacts permission.
    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
