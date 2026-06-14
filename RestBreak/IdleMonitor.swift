import Foundation
import IOKit

/// Reads how long the user has been idle (no keyboard/mouse input) system-wide,
/// via the IOHIDSystem registry. No special permissions required.
enum IdleMonitor {
    static func idleSeconds() -> TimeInterval {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"), &iterator) == KERN_SUCCESS else {
            return 0
        }
        defer { IOObjectRelease(iterator) }

        let entry = IOIteratorNext(iterator)
        guard entry != 0 else { return 0 }
        defer { IOObjectRelease(entry) }

        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(entry, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = properties?.takeRetainedValue() as? [String: Any],
              let idle = dict["HIDIdleTime"] as? NSNumber
        else { return 0 }

        return idle.doubleValue / 1_000_000_000.0   // nanoseconds -> seconds
    }
}
