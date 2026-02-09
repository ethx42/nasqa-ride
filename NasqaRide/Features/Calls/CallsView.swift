import ContactsUI
import SwiftUI

/// Full calls management screen with glove-friendly favorites grid, recent calls list,
/// and contact picker for adding favorites. Replaces CallsPlaceholderView.
///
/// Layout:
/// 1. Favorites grid with giant tap-to-call cards (2 columns, 60pt minimum)
/// 2. Recent calls list with call-back GloveButtons
/// 3. Siri hands-free tip at the bottom
struct CallsView: View {
    @Environment(ContactsService.self) private var contactsService
    @Environment(CallObserverService.self) private var callObserverService
    @State private var viewModel = CallsViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // MARK: - Favorites Section

                favoritesSection

                // MARK: - Recent Calls Section

                recentCallsSection

                // MARK: - Siri Tip

                siriTip
            }
            .padding(NasqaTheme.screenEdgeMargin)
        }
        .sheet(isPresented: $viewModel.showingContactPicker) {
            ContactPickerWrapper { contact in
                contactsService.addFavorite(contact)
            }
        }
        .alert(
            "Contacts Access Required",
            isPresented: $viewModel.showingPermissionAlert
        ) {
            Button("Open Settings") {
                viewModel.openSettings()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("NasqaRide needs access to your contacts to add favorites. Please enable Contacts access in Settings.")
        }
        .task {
            await viewModel.requestContactsAccessIfNeeded(contactsService: contactsService)
        }
    }

    // MARK: - Favorites Section

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Favorites")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                GloveButton(action: { addFavoriteTapped() }) {
                    Image(systemName: "plus")
                        .font(.title3)
                }
            }

            if contactsService.favorites.isEmpty {
                emptyFavoritesView
            } else {
                favoritesGrid
            }
        }
    }

    private var emptyFavoritesView: some View {
        VStack(spacing: 16) {
            Text("No Favorites")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text("Add contacts for quick one-tap calling")
                .font(.subheadline)
                .foregroundStyle(.tertiary)

            GloveButton(action: { addFavoriteTapped() }) {
                Label("Add Contact", systemImage: "person.badge.plus")
                    .font(.headline)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private var favoritesGrid: some View {
        let columns = [
            GridItem(.flexible(), spacing: 16),
            GridItem(.flexible(), spacing: 16),
        ]

        return LazyVGrid(columns: columns, spacing: 16) {
            ForEach(contactsService.favorites) { favorite in
                favoriteCard(for: favorite)
            }
        }
    }

    private func favoriteCard(for favorite: FavoriteContact) -> some View {
        Button(action: {
            contactsService.initiateCall(
                phoneNumber: favorite.phoneNumber,
                contactName: favorite.displayName,
                callObserver: callObserverService
            )
        }) {
            VStack(spacing: 8) {
                // Initials circle
                Circle()
                    .fill(Color.accentColor.opacity(0.2))
                    .frame(width: 60, height: 60)
                    .overlay {
                        Text(initials(for: favorite.displayName))
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.accentColor)
                    }

                // Display name
                Text(favorite.displayName)
                    .font(.headline)
                    .lineLimit(1)
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: NasqaTheme.minimumTouchTarget)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: NasqaTheme.primaryButtonCornerRadius)
                    .fill(Color(.systemGray6))
            )
        }
        .contextMenu {
            Button(role: .destructive) {
                contactsService.removeFavorite(id: favorite.id)
            } label: {
                Label("Remove from Favorites", systemImage: "trash")
            }
        }
    }

    // MARK: - Recent Calls Section

    private var recentCallsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recents")
                .font(.title2)
                .fontWeight(.bold)

            if contactsService.recentCalls.isEmpty {
                Text("No recent calls")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 24)
            } else {
                recentCallsList
            }
        }
    }

    private var recentCallsList: some View {
        VStack(spacing: 4) {
            ForEach(contactsService.recentCalls.prefix(20)) { call in
                recentCallRow(for: call)
            }
        }
    }

    private func recentCallRow(for call: RecentCall) -> some View {
        HStack(spacing: 12) {
            // Direction icon
            Image(systemName: call.isOutgoing ? "phone.arrow.up.right" : "phone.arrow.down.left")
                .font(.body)
                .foregroundStyle(call.isOutgoing ? Color.accentColor : .green)
                .frame(width: 24)

            // Contact info
            VStack(alignment: .leading, spacing: 2) {
                Text(call.contactName.isEmpty ? call.phoneNumber : call.contactName)
                    .font(.body)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    if !call.contactName.isEmpty {
                        Text(call.phoneNumber)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Text(call.date, style: .relative)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Call-back button
            GloveButton(action: {
                contactsService.initiateCall(
                    phoneNumber: call.phoneNumber,
                    contactName: call.contactName,
                    callObserver: callObserverService
                )
            }) {
                Image(systemName: "phone.fill")
                    .font(.body)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .frame(minHeight: NasqaTheme.minimumTouchTarget)
    }

    // MARK: - Siri Tip

    private var siriTip: some View {
        Text("Say \"Hey Siri, call [name]\" to call hands-free")
            .font(.caption)
            .foregroundStyle(.tertiary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
    }

    // MARK: - Helpers

    private func addFavoriteTapped() {
        if contactsService.hasContactsAccess {
            viewModel.showingContactPicker = true
        } else {
            Task {
                await viewModel.requestContactsAccessIfNeeded(contactsService: contactsService)
            }
        }
    }

    private func initials(for name: String) -> String {
        let components = name.components(separatedBy: " ")
        let initials = components.compactMap { $0.first }.prefix(2)
        return String(initials).uppercased()
    }
}

// MARK: - Contact Picker Wrapper

/// UIViewControllerRepresentable wrapper for CNContactPickerViewController.
/// Presents the system contact picker and returns the selected CNContact.
struct ContactPickerWrapper: UIViewControllerRepresentable {
    let onContactSelected: (CNContact) -> Void

    func makeUIViewController(context: Context) -> CNContactPickerViewController {
        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_: CNContactPickerViewController, context _: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onContactSelected: onContactSelected)
    }

    class Coordinator: NSObject, CNContactPickerDelegate {
        let onContactSelected: (CNContact) -> Void
        /// Guards against known iOS bug where CNContactPickerDelegate fires didSelect multiple times
        /// for a single picker presentation. Prevents duplicate favorites.
        private var hasSelected = false

        init(onContactSelected: @escaping (CNContact) -> Void) {
            self.onContactSelected = onContactSelected
        }

        func contactPicker(_: CNContactPickerViewController, didSelect contact: CNContact) {
            guard !hasSelected else { return }
            hasSelected = true
            onContactSelected(contact)
        }

        func contactPickerDidCancel(_: CNContactPickerViewController) {
            // Dismiss handled automatically by SwiftUI sheet
        }
    }
}
