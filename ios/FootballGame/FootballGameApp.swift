import SwiftUI
import UIKit

@main
struct FootballGameApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    // A football match is 60 seconds of holding a joystick with
                    // no taps registering on the OS, so stop iPadOS dimming the
                    // screen mid-game.
                    UIApplication.shared.isIdleTimerDisabled = true
                }
                .onDisappear {
                    UIApplication.shared.isIdleTimerDisabled = false
                }
        }
    }
}
