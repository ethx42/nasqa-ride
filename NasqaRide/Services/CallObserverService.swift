import CallKit
import Foundation

/// Wraps CXCallObserver to detect incoming, connected, and ended phone calls.
///
/// Exposes reactive @Observable state for the UI to display incoming call overlays
/// and active call banners. Supports deferred outgoing call record creation via
/// `onOutgoingCallConnected` callback.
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

    // MARK: - Call Tracking

    /// Phone number of the outgoing call being initiated (set by ContactsService before opening tel: URL).
    var pendingOutgoingNumber: String?
    /// Contact name for the pending outgoing call.
    var pendingOutgoingName: String?

    /// Called when an outgoing call connects. Parameters: (phoneNumber, contactName).
    /// Used by ContactsService (wired in NasqaRideApp) to create RecentCall only when the call actually connects.
    var onOutgoingCallConnected: ((String, String) -> Void)?

    // MARK: - Private

    /// Stored as property to prevent deallocation (CXCallObserver is deallocated
    /// if nothing holds a strong reference, causing delegate to stop receiving callbacks).
    private let callObserver = CXCallObserver()

    /// UUID of the call currently being tracked, prevents cross-talk between multiple CXCall callbacks.
    private var activeCallUUID: UUID?

    // MARK: - Initialization

    override init() {
        super.init()
        callObserver.setDelegate(self, queue: .main)
    }

    // MARK: - CXCallObserverDelegate

    nonisolated func callObserver(_: CXCallObserver, callChanged call: CXCall) {
        Task { @MainActor in
            if call.hasEnded {
                // Unconditionally reset ALL state when any call ends.
                // This prevents orphan timers, ghost active-call state, and leaked pending data.
                hasActiveCall = false
                hasIncomingCall = false
                callStartTime = nil
                activeCallUUID = nil
                pendingOutgoingNumber = nil
                pendingOutgoingName = nil
            } else if call.hasConnected {
                // Call connected (either incoming accepted or outgoing connected)
                hasActiveCall = true
                hasIncomingCall = false
                activeCallUUID = call.uuid

                // Only set callStartTime once per call
                if callStartTime == nil {
                    callStartTime = Date()
                }

                // If this was an outgoing call we initiated, notify for deferred record creation
                if let number = pendingOutgoingNumber {
                    let name = pendingOutgoingName ?? ""
                    onOutgoingCallConnected?(number, name)
                    pendingOutgoingNumber = nil
                    pendingOutgoingName = nil
                }
            } else if !call.isOutgoing, !call.hasConnected, !call.hasEnded {
                // Incoming call ringing
                hasIncomingCall = true
                activeCallUUID = call.uuid
            } else if call.isOutgoing, !call.hasConnected, !call.hasEnded {
                // Outgoing call dialing (not yet connected)
                // Don't set hasActiveCall yet -- wait for hasConnected
                activeCallUUID = call.uuid
            }
        }
    }
}
