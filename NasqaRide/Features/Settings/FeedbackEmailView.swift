import MessageUI
import SwiftUI

/// UIViewControllerRepresentable wrapping MFMailComposeViewController
/// for sending feedback emails with pre-filled diagnostic info.
struct FeedbackEmailView: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let iosVersion = UIDevice.current.systemVersion
        let device = UIDevice.current.model

        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setToRecipients(["feedback@nasqaride.app"])
        composer.setSubject("Nasqa Ride Feedback v\(version)")
        composer.setMessageBody(
            """


            ---
            App: Nasqa Ride v\(version) (\(build))
            iOS: \(iosVersion)
            Device: \(device)
            """,
            isHTML: false
        )
        return composer
    }

    func updateUIViewController(_: MFMailComposeViewController, context _: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(dismiss: dismiss)
    }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let dismiss: DismissAction

        init(dismiss: DismissAction) {
            self.dismiss = dismiss
        }

        func mailComposeController(
            _: MFMailComposeViewController,
            didFinishWith _: MFMailComposeResult,
            error _: Error?
        ) {
            dismiss()
        }
    }
}
