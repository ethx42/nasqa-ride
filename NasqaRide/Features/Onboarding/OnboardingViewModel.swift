import SwiftUI

@Observable
@MainActor
class OnboardingViewModel {
    var currentStep: Int = 0

    func advanceTo(_ step: Int) {
        currentStep = step
    }
}
