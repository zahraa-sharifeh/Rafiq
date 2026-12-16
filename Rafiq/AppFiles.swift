import Foundation

enum AppFiles {
    static func file(_ name: String) -> URL? {
        do {
            let folder = try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            return folder.appendingPathComponent(name)
        } catch {
            return nil
        }
    }
}
