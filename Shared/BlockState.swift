import Foundation

/// Desired enforcement state written by the app and read by the daemon.
/// The daemon reconciles /etc/hosts to match `blocked`.
struct BlockState: Codable {
    var blocked: Bool
    var updatedAt: Date

    init(blocked: Bool, updatedAt: Date = Date()) {
        self.blocked = blocked
        self.updatedAt = updatedAt
    }
}
