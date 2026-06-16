import Foundation
import CoreAudio
import CoreMediaIO

/// Reports whether the microphone or camera is currently in use by *any* process
/// on the system, by reading the device-state properties
/// `kAudioDevicePropertyDeviceIsRunningSomewhere` (CoreAudio) and
/// `kCMIODevicePropertyDeviceIsRunningSomewhere` (CoreMediaIO).
///
/// Reading these properties does **not** open a capture stream, so it needs no
/// microphone/camera permission and triggers no TCC prompt. Muting in a
/// conferencing app keeps the device *running*, so "in a call" correctly stays
/// true while muted.
///
/// `isActive()` is debounced: once the raw signal goes quiet it keeps reporting
/// active for a few ticks, smoothing over the brief gap when switching between
/// calls. Every system read fails *open* — any error is treated as "not active"
/// so a transient API glitch can never permanently suppress breaks.
struct CaptureMonitor {
    /// ~3 s of settle at the app's 1 s tick rate.
    private let settleTicks = 3
    private var holdTicks = 0

    /// Call once per tick. Returns the debounced "mic or camera in use" signal.
    mutating func isActive() -> Bool {
        if Self.isMicInUse() || Self.isCameraInUse() {
            holdTicks = settleTicks
            return true
        }
        if holdTicks > 0 {
            holdTicks -= 1
            return true
        }
        return false
    }

    // MARK: - Microphone (CoreAudio)

    private static func isMicInUse() -> Bool {
        for device in audioDevices() where hasInputStreams(device) {
            if isRunningSomewhere(device) { return true }
        }
        return false
    }

    private static func audioDevices() -> [AudioObjectID] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(
            AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size) == noErr,
            size > 0 else { return [] }

        let count = Int(size) / MemoryLayout<AudioObjectID>.size
        var ids = [AudioObjectID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &ids) == noErr
        else { return [] }
        return ids
    }

    private static func hasInputStreams(_ device: AudioObjectID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreams,
            mScope: kAudioObjectPropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(device, &address, 0, nil, &size) == noErr else { return false }
        return size > 0
    }

    private static func isRunningSomewhere(_ device: AudioObjectID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var running: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &running) == noErr else { return false }
        return running != 0
    }

    // MARK: - Camera (CoreMediaIO)

    private static func isCameraInUse() -> Bool {
        for device in cameraDevices() {
            if isCameraRunning(device) { return true }
        }
        return false
    }

    private static func cameraDevices() -> [CMIOObjectID] {
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
        var size: UInt32 = 0
        guard CMIOObjectGetPropertyDataSize(
            CMIOObjectID(kCMIOObjectSystemObject), &address, 0, nil, &size) == noErr,
            size > 0 else { return [] }

        let count = Int(size) / MemoryLayout<CMIOObjectID>.size
        var ids = [CMIOObjectID](repeating: 0, count: count)
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(
            CMIOObjectID(kCMIOObjectSystemObject), &address, 0, nil, size, &used, &ids) == noErr
        else { return [] }
        return ids
    }

    private static func isCameraRunning(_ device: CMIOObjectID) -> Bool {
        var address = CMIOObjectPropertyAddress(
            mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere),
            mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeWildcard),
            mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementWildcard))
        var running: UInt32 = 0
        var used: UInt32 = 0
        guard CMIOObjectGetPropertyData(
            device, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &used, &running) == noErr
        else { return false }
        return running != 0
    }
}
