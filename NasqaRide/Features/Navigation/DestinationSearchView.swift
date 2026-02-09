import MapKit
import SwiftUI

struct DestinationSearchView: View {
    @Environment(SearchService.self) private var searchService
    @State private var searchText: String = ""

    let onDestinationSelected: (MKMapItem) -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            searchBar
            resultsList
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            Spacer()
            GloveButton(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.title2)
                    .foregroundStyle(.primary)
            }
        }
        .padding(.horizontal, NasqaTheme.screenEdgeMargin)
        .padding(.top, 8)
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .font(.title3)

            TextField("Search destination", text: $searchText)
                .autocorrectionDisabled()
                .textFieldStyle(.plain)
                .font(.headline)

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    searchService.clearSearch()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.title3)
                }
                .frame(minWidth: 44, minHeight: 44)
            }
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, NasqaTheme.screenEdgeMargin)
        .onChange(of: searchText) { _, newValue in
            searchService.updateSearch(query: newValue)
        }
    }

    // MARK: - Results List

    private var resultsList: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(searchService.completions, id: \.self) { completion in
                    completionRow(for: completion)
                }
            }
            .padding(.top, 8)
        }
    }

    private func completionRow(for completion: MKLocalSearchCompletion) -> some View {
        Button {
            Task {
                if let mapItem = await searchService.resolveCompletion(completion) {
                    onDestinationSelected(mapItem)
                }
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(completion.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(completion.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .frame(minHeight: NasqaTheme.minimumTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
