import MapKit

@Observable
class SearchService: NSObject, MKLocalSearchCompleterDelegate {
    private let completer = MKLocalSearchCompleter()

    var completions: [MKLocalSearchCompletion] = []
    var isSearching: Bool = false
    var searchError: Error?

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }

    func updateSearch(query: String) {
        if query.isEmpty {
            completions = []
            isSearching = false
            return
        }
        isSearching = true
        completer.queryFragment = query
    }

    func resolveCompletion(_ completion: MKLocalSearchCompletion) async -> MKMapItem? {
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        do {
            let response = try await search.start()
            return response.mapItems.first
        } catch {
            searchError = error
            return nil
        }
    }

    func clearSearch() {
        completions = []
        completer.queryFragment = ""
        isSearching = false
        searchError = nil
    }

    // MARK: - MKLocalSearchCompleterDelegate

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        completions = completer.results
        isSearching = false
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        completions = []
        searchError = error
        isSearching = false
    }
}
