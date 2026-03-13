import Foundation
import Cocoa

@main
struct FoolApp {
    static func main() {
        // Accessibility Check
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options as CFDictionary)
        
        if !accessEnabled {
            print("Accessibility permissions required. Please grant them in System Settings.")
            exit(1)
        }
        
        print("FoolApp started. Type 'pippo' to exit.")
        print("Hide this terminal to prank someone.")
        
        // Initialize Engine
        let engine = GlobalKeyEngine()
        engine.start()
        
        // Start RunLoop
        CFRunLoopRun()
    }
}
