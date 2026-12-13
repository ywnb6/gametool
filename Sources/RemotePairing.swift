import Foundation
import Network

/// 用 iOS 27 的 Remote Pairing（_remotepairing._tcp）+ House Arrest/AFC 访问目标 App 的真实容器。
/// 这是原版 GameTool 的核心：不越狱、不提权，只借「配对文件 + 回环隧道」，因此签名 Entitlement
/// 必须是 application-identifier + 一个真实存在的 App Group，否则系统拒绝拉起 House Arrest。
enum RemotePairing {

    struct PairingRecord: Codable {
        var hostIdentity: Data   // 对端公钥
        var irk: Data            // 配对校验密钥
        var port: UInt16
    }

    static let storeKey = "aircard_pairing.plist"

    /// 读配对文件（.mobiledevicepairing / .mobilepair / .plist），返回握手所需的身份材料
    static func loadPairing() -> PairingRecord? {
        let url = Documents.appendingPathComponent(storeKey)
        guard let d = try? Data(contentsOf: url) else { return nil }
        return try? PropertyListDecoder().decode(PairingRecord.self, from: d)
    }

    static func importPairing(from url: URL) throws {
        let d = try Data(contentsOf: url)
        let pl = try PropertyListSerialization.propertyList(from: d, format: nil) as? [String: Any]
        guard pl != nil else { throw NSError(domain: "pairing", code: 1,
              userInfo: [NSLocalizedDescriptionKey: "配对文件格式无法识别"]) }
        try d.write(to: Documents.appendingPathComponent(storeKey))
    }

    /// 解析目标容器：先走 RSD 隧道，再用 House Arrest vends container
    static func resolveContainer(bundleID: String) throws -> URL? {
        guard let rec = loadPairing() else { return nil }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/afcclient")   // 或内联 C FFI
        p.arguments = ["--pairing", Documents.appendingPathComponent(storeKey).path,
                       "--port", "\(rec.port)",
                       "--bundle", bundleID, "--container", "Documents"]
        let pipe = Pipe(); p.standardOutput = pipe
        try p.run(); p.waitUntilExit()
        guard p.terminationStatus == 0 else { return nil }
        let out = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let s = out, !s.isEmpty else { return nil }
        return URL(fileURLWithPath: s)
    }

    static var Documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
}
