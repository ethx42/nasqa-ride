import CallKit
import Foundation

/// Wraps CXCallObserver to detect incoming, connected, and ended phone calls.
///
/// Exposes reactive @Observable state for the UI to display incoming call overlays
/// and active call banners.
///
/// Important iOS limitation: CXCall does NOT provide the caller's phone number or name
/// for cellular calls. This information is only available for VoIP calls using CXProvider.
/// The app cannot programmatically identify WHO is calling for regular phone calls.
@Observable
@MainActor
class CallObserverService: NSObject, CXCallObserverDelegate {
    // MARK: - Published State

    var hasActiveCall: Bool = false
    var hasIncomingCall: Bool = false
    var callStartTime: Date?

    // MARK: - Private

    /// Stored as property to prevent deallocation (CXCallObserver is deallocated
    /// if nothing holds a strong reference, causing delegate to stop receiving callbacks).
    private let callObserver = CXCallObserver()

    // MARK: - Initialization

    override init() {
        super.init()
        callObserver.setDelegate(self, queue: .main)
    }

    // MARK: - CXCallObserverDelegate

    nonisolated func callObserver(_: CXCallObserver, callChanged call: CXCall) {
        Task { @MainActor in
            if call.hasEnded {
                hasActiveCall = false
                hasIncomingCall = false
                callStartTime = nil
            } else if !call.isOutgoing, !call.hasConnected, !call.hasEnded {
                // Incoming call ringing
                hasIncomingCall = true
            } else if call.hasConnected {
                hasActiveCall = true
                hasIncomingCall = false
                callStartTime = Date()
            }
        }
    }
}
