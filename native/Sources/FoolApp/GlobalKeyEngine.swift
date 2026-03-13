import Foundation
import CoreGraphics
import Cocoa

class GlobalKeyEngine {
    private let secretCode = "pippo"
    private let prankPhrase = " scemo chi legge "
    private var buffer: [String] = []
    private var phraseIndex = 0
    private var eventTap: CFMachPort?
    private var clickCount = 0
    private var keyPressCount = 0
    
    static var shared: GlobalKeyEngine?
    
    init() {
        GlobalKeyEngine.shared = self
    }
    
    func start() {
        var eventMask = (1 << CGEventType.keyDown.rawValue)
        eventMask |= (1 << CGEventType.keyUp.rawValue)
        eventMask |= (1 << CGEventType.mouseMoved.rawValue)
        eventMask |= (1 << CGEventType.leftMouseDown.rawValue)
        eventMask |= (1 << CGEventType.leftMouseUp.rawValue)
        eventMask |= (1 << CGEventType.leftMouseDragged.rawValue)
        eventMask |= (1 << CGEventType.rightMouseDown.rawValue)
        eventMask |= (1 << CGEventType.rightMouseUp.rawValue)
        eventMask |= (1 << CGEventType.rightMouseDragged.rawValue)
        
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in
                return GlobalKeyEngine.shared?.handle(proxy: proxy, type: type, event: event)
            },
            userInfo: nil
        ) else {
            print("Failed to create event tap. Check permissions.")
            exit(1)
        }
        
        self.eventTap = tap
        
        let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        
        // Open popup immediately on start
        openFirefox()
    }
    
    func handle(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        // Pass through injected events
        if event.getIntegerValueField(.eventSourceUserData) == 0xDEADBEEF {
            return Unmanaged.passRetained(event)
        }
        
        // --- MOUSE LOGIC ---
        if type == .mouseMoved || type == .leftMouseDragged || type == .rightMouseDragged {
            // Invert Pointer
            let deltaX = event.getDoubleValueField(.mouseEventDeltaX)
            let deltaY = event.getDoubleValueField(.mouseEventDeltaY)
            
            // Negate deltas
            event.setDoubleValueField(.mouseEventDeltaX, value: -deltaX)
            event.setDoubleValueField(.mouseEventDeltaY, value: -deltaY)
            
            // Clamping removed as requested
            
            return Unmanaged.passRetained(event)
        }
        
        if type == .leftMouseDown || type == .rightMouseDown {
            // Count clicks
            clickCount += 1
            
            if clickCount > 17 {
                clickCount = 0
                lockScreen()
            } else if clickCount > 5 && clickCount % 5 == 0 { 
                // Rick roll every 5 clicks after 5? Or just once?
                // User said "if clicks > 5". 
                // Let's keep it activating periodically or just once?
                // The previous logic reset clickCount to 0. 
                // Now we need to reach 25. So we shouldn't reset to 0 at 5.
                openFirefox()
            }
            
            // User requirement: Clicking also types "scemo chi legge"
            for char in prankPhrase {
                injectKeystroke(char: String(char))
            }
            
            // Suppress click
            return nil
        } else if type == .leftMouseUp || type == .rightMouseUp {
            // Suppress click release too
            return nil
        }
        
        // --- KEYBOARD LOGIC ---
        
        // Key codes for special keys
        let tabKeyCode: Int64 = 48
        let leftArrowKeyCode: Int64 = 123
        let rightArrowKeyCode: Int64 = 124
        let downArrowKeyCode: Int64 = 125
        let upArrowKeyCode: Int64 = 126
        let specialKeyCodes: [Int64] = [tabKeyCode, leftArrowKeyCode, rightArrowKeyCode, downArrowKeyCode, upArrowKeyCode]
        
        // Get keyCode for special key detection
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let isSpecialKey = specialKeyCodes.contains(keyCode)
        
        // Get character
        var char = ""
        if let nsEvent = NSEvent(cgEvent: event), let chars = nsEvent.characters {
            char = chars
        }
        
        // Handle special keys (Tab, Arrows)
        if isSpecialKey {
            if type == .keyDown {
                for char in prankPhrase {
                    injectKeystroke(char: String(char))
                }
            }
            return nil  // Suppress both keyDown and keyUp for special keys
        }
        
        if char.isEmpty {
            return Unmanaged.passRetained(event)
        }
        
        if type == .keyDown {
            let lowerChar = char.lowercased()
            
            // Track key presses for TextEdit prank
            keyPressCount += 1
            if keyPressCount > 10 {
                keyPressCount = 0
                openTextEditAndType()
            }
            
            // 1. Maintain buffer
            buffer.append(lowerChar)
            if buffer.count > 10 {
                buffer.removeFirst()
            }
            if buffer.joined().hasSuffix(secretCode) {
                print("Unlock code detected. Exiting.")
                exit(0)
            }
            
            // 2. Prank Logic
            if isLetter(lowerChar) {
                // User requirement: Types "scemo chi legge" all at once
                for char in prankPhrase {
                    injectKeystroke(char: String(char))
                }
                return nil
            }
        } else if type == .keyUp {
            let lowerChar = char.lowercased()
            if isLetter(lowerChar) {
                return nil
            }
        }
        
        return Unmanaged.passRetained(event)
    }
    
    private func createMouseClick(proxy: CGEventTapProxy, type: CGEventType, location: CGPoint) -> Unmanaged<CGEvent>? {
        guard let newEvent = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: location, mouseButton: type == .leftMouseDown || type == .leftMouseUp ? .left : .right) else {
            return nil
        }
        newEvent.setIntegerValueField(.eventSourceUserData, value: 0xDEADBEEF)
        return Unmanaged.passRetained(newEvent)
    }
    
    private func injectKeystroke(char: String) {
        if let down = createEvent(from: char, keyDown: true) {
            down.post(tap: .cghidEventTap)
        }
        if let up = createEvent(from: char, keyDown: false) {
            up.post(tap: .cghidEventTap)
        }
    }
    
    private func createEvent(from string: String, keyDown: Bool) -> CGEvent? {
        guard let event = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: keyDown) else { return nil }
        var chars = Array(string.utf16)
        event.keyboardSetUnicodeString(stringLength: chars.count, unicodeString: &chars)
        event.setIntegerValueField(.eventSourceUserData, value: 0xDEADBEEF)
        return event
    }
    
    private func isLetter(_ str: String) -> Bool {
        guard let first = str.first else { return false }
        return first.isLetter
    }
    
    private func openFirefox() {
        print("Opening Browser (Rick Roll)...")
        // Just open a URL, this triggers the default browser
        let task = Process()
        task.launchPath = "/usr/bin/open"
        task.arguments = ["https://google.com   "] 
        try? task.run()
    }
    
    private func lockScreen() {
        print("Locking Screen (Simulating Cmd+Ctrl+Q)...")
        
        // Simulate Command + Control + Q
        // Q keycode = 12
        let qKey: CGKeyCode = 12
        let flags: CGEventFlags = [.maskCommand, .maskControl]
        
        guard let down = CGEvent(keyboardEventSource: nil, virtualKey: qKey, keyDown: true),
              let up = CGEvent(keyboardEventSource: nil, virtualKey: qKey, keyDown: false) else {
            return
        }
        
        down.flags = flags
        up.flags = flags
        
        // Tag with our magic number so WE ignore it (pass it through)
        down.setIntegerValueField(.eventSourceUserData, value: 0xDEADBEEF)
        up.setIntegerValueField(.eventSourceUserData, value: 0xDEADBEEF)
        
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }
    
    private func openTextEditAndType() {
        print("Opening TextEdit and typing SCEMO...")
        
        // Open TextEdit
        let task = Process()
        task.launchPath = "/usr/bin/open"
        task.arguments = ["-a", "TextEdit"]
        try? task.run()
        task.waitUntilExit()
        
        // Wait for TextEdit to open and become active
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            // Type "SCEMO"
            let message = "SCEMO"
            for char in message {
                self?.injectKeystroke(char: String(char))
            }
        }
    }
}
