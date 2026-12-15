import Foundation

/// Events emitted by `MeetingDetector`.
public enum MeetingEvent: Equatable {
    case callStarted
    case callEnded
}

/// Decides whether a video call is in progress from two raw signals:
/// the microphone is in use by some process, and a known call app is running.
/// Debounced: a call must look active for `startDelay` seconds before it is reported,
/// and look inactive for `endDelay` seconds before it is reported as ended.
public struct MeetingDetector {
    public let startDelay: TimeInterval
    public let endDelay: TimeInterval
    public private(set) var inCall = false

    private var candidateSince: Date?
    private var idleSince: Date?

    public init(startDelay: TimeInterval = 3, endDelay: TimeInterval = 10) {
        self.startDelay = startDelay
        self.endDelay = endDelay
    }

    /// Feed the current signals; returns an event when the debounced state changes.
    public mutating func update(micActive: Bool, callAppRunning: Bool, now: Date) -> MeetingEvent? {
        let active = micActive && callAppRunning
        if active {
            idleSince = nil
            if inCall { return nil }
            let since = candidateSince ?? now
            candidateSince = since
            if now.timeIntervalSince(since) >= startDelay {
                inCall = true
                candidateSince = nil
                return .callStarted
            }
            return nil
        }
        candidateSince = nil
        guard inCall else { return nil }
        let since = idleSince ?? now
        idleSince = since
        if now.timeIntervalSince(since) >= endDelay {
            inCall = false
            idleSince = nil
            return .callEnded
        }
        return nil
    }
}
