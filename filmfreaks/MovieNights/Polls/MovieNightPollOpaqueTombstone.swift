import Foundation

nonisolated enum MovieNightPollOpaqueTombstone {
    static func key(groupID: String, recordName: String) -> String {
        "opaque." + Data(groupID.utf8).base64EncodedString() + "." + Data(recordName.utf8).base64EncodedString()
    }
}
