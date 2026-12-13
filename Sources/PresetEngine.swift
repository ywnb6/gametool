import Foundation

// MARK: - 预设包模型
struct PresetItem: Identifiable, Hashable {
    let id: String          // 文件名
    var title: String       // 展示名
    var subtitle: String    // 描述
    let fileName: String
    var bytes: Int
    var fileCount: Int
}

// MARK: - 包内单文件
struct PresetFile: Identifiable {
    var id: String { path }
    let path: String        // Container 下的相对路径
    let size: Int
    let target: String      // 落到游戏容器的哪个位置
}

// MARK: - 应用结果
enum PresetApplyOutcome {
    case success(count: Int, elapsed: Double)
    case failed(String)
}

// MARK: - 内置预设元数据（跟原版截图对齐）
enum PresetCatalog {
    static let meta: [String: (String, String)] = [
        "单广角": ("单广角", "单广角不带画质"),
        "单广角+200亮度": ("单广角 + 200亮度", "广角和全画质（默认画质为流畅）"),
        "渲染优化-2k-流畅120鲜艳抗开=广角200": ("单广角 + 全画质120 + 200亮度 + 渲染优化", "广角和全画质以及渲染优化（优化流畅度进烟不卡顿）"),
        "和平高清120": ("单广角 + 高清120 + 200亮度", "广角和高清 120"),
        "高清120": ("高清120", "三角洲行动（dfm）配置")
    ]
}

// MARK: - 容器定位
enum ContainerLocator {
    static let pubg = "com.tencent.tmgp.pubgmhd"
    static let dfm  = "com.tencent.tmgp.dfm"

    /// 有配对文件就借 Remote Pairing 拿真实容器；没有就落到 App 本地沙盒，只导出不写游戏
    static func resolve(bundleID: String) throws -> URL {
        if let real = try? RemotePairing.resolveContainer(bundleID: bundleID), let real { return real }
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fake = base.appendingPathComponent("SharedContainer/\(bundleID)", isDirectory: true)
        try FileManager.default.createDirectory(at: fake, withIntermediateDirectories: true)
        return fake
    }
}

// MARK: - 核心引擎
enum PresetEngine {

    static let backupDirName = "gametool-original-backups"

    // MARK: 扫描 App 内打进来的 .imazingapp
    static func scanBundledPresets() -> [PresetItem] {
        let fm = FileManager.default
        guard let dir = Bundle.main.url(forResource: "Presets", withExtension: nil) else { return [] }
        guard let names = try? fm.contentsOfDirectory(atPath: dir.path) else { return [] }
        return names.filter { $0.hasSuffix(".imazingapp") }
            .compactMap { name -> PresetItem? in
                let base = (name as NSString).deletingPathExtension
                let full = dir.appendingPathComponent(name)
                let attrs = try? fm.attributesOfItem(atPath: full.path)
                let size = (attrs?[.size] as? NSNumber)?.intValue ?? 0
                let (t, s) = PresetCatalog.meta[base] ?? (base, "")
                // 数一下包内文件数（标准 ZIP 头计数不靠解压）
                let count = countZipEntries(full)
                return PresetItem(id: name, title: t, subtitle: s, fileName: name, bytes: size, fileCount: count)
            }
            .sorted { $0.bytes > $1.bytes }
    }

    /// 只读 ZIP 的 central directory 统计条目数
    static func countZipEntries(_ url: URL) -> Int {
        guard let fh = try? FileHandle(forReadingFrom: url) else { return 0 }
        defer { try? fh.close() }
        let size = (try? fh.seekToEnd()) ?? 0
        guard size > 22 else { return 0 }
        // 找 EOCD
        let tailLen: UInt64 = 66560
        let start = size > tailLen ? size - tailLen : 0
        try? fh.seek(toOffset: start)
        guard let data = try? fh.read(upToCount: Int(size - start)) else { return 0 }
        let sig: [UInt8] = [0x50, 0x4b, 0x05, 0x06]
        var i = data.count - 22
        while i >= 0 {
            if Array(data[i..<i+4]) == sig {
                let n = data.withUnsafeBytes { $0.load(fromByteOffset: i + 10, as: UInt16.self) }
                return Int(UInt16(littleEndian: n))
            }
            i -= 1
        }
        return 0
    }

    // MARK: 解包并列出内容
    static func listFiles(preset: URL) throws -> [PresetFile] {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("peek-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: tmp) }
        try Archive.unzip(preset, into: tmp)
        let root = tmp.appendingPathComponent("Container")
        guard FileManager.default.fileExists(atPath: root.path) else { return [] }
        let rels = Archive.relativeFiles(root: root)
        return rels.compactMap { rel in
            let p = root.appendingPathComponent(rel)
            let sz = (try? FileManager.default.attributesOfItem(atPath: p.path)[.size] as? NSNumber)?.intValue ?? 0
            return PresetFile(path: rel, size: sz, target: rel)
        }.sorted { $0.path < $1.path }
    }

    // MARK: 备份
    @discardableResult
    static func backupOriginal(container: URL, files: [String]) throws -> URL {
        let fm = FileManager.default
        let bdir = container.appendingPathComponent(".\(backupDirName)")
        try fm.createDirectory(at: bdir, withIntermediateDirectories: true)
        var manifest: [String: [String: Any]] = [:]
        for rel in files {
            let src = container.appendingPathComponent(rel)
            let exists = fm.fileExists(atPath: src.path)
            var e: [String: Any] = ["present": exists]
            if exists, let a = try? fm.attributesOfItem(atPath: src.path) {
                e["perms"] = (a[.posixPermissions] as? NSNumber)?.intValue ?? 0o644
                let dst = bdir.appendingPathComponent("files").appendingPathComponent(rel)
                try? fm.createDirectory(at: dst.deletingLastPathComponent(), withIntermediateDirectories: true)
                try? fm.removeItem(at: dst)
                try fm.copyItem(at: src, to: dst)
                e["backedUp"] = true
            } else { e["backedUp"] = false }
            manifest[rel] = e
        }
        let mURL = bdir.appendingPathComponent("original-backup-manifest.plist")
        let data = try PropertyListSerialization.data(fromPropertyList: manifest, format: .xml, options: 0)
        try data.write(to: mURL, options: .atomic)
        return mURL
    }

    // MARK: 应用
    static func apply(preset presetURL: URL, container: URL) throws -> PresetApplyOutcome {
        let t0 = Date()
        let fm = FileManager.default
        let unzip = container.appendingPathComponent(".gametool-unzip-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: unzip) }
        try Archive.unzip(presetURL, into: unzip)

        let root = unzip.appendingPathComponent("Container")
        guard fm.fileExists(atPath: root.path) else { return .failed("预设包缺少 Container/ 目录") }

        // 跳过的系统杂项
        let skipPrefix = [".beacon", ".lock", "Payload/", "_"]
        let rels = Archive.relativeFiles(root: root).filter { rel in
            !skipPrefix.contains(where: { rel.hasPrefix($0) })
        }
        guard !rels.isEmpty else { return .failed("预设包没有可写入的文件") }

        try backupOriginal(container: container, files: rels)

        var written = 0
        for rel in rels {
            let src = root.appendingPathComponent(rel)
            let dst = container.appendingPathComponent(rel)
            try fm.createDirectory(at: dst.deletingLastPathComponent(), withIntermediateDirectories: true)
            let tmp = dst.deletingLastPathComponent()
                .appendingPathComponent(".gametool-replacement-\(UUID().uuidString.prefix(8))")
            try? fm.removeItem(at: tmp)
            try fm.copyItem(at: src, to: tmp)
            if fm.fileExists(atPath: dst.path) { try fm.removeItem(at: dst) }
            try fm.moveItem(at: tmp, to: dst)
            written += 1
        }
        return .success(count: written, elapsed: Date().timeIntervalSince(t0))
    }

    // MARK: 恢复
    static func restore(container: URL) throws -> PresetApplyOutcome {
        let t0 = Date()
        let fm = FileManager.default
        let bdir = container.appendingPathComponent(".\(backupDirName)")
        let mURL = bdir.appendingPathComponent("original-backup-manifest.plist")
        guard let data = try? Data(contentsOf: mURL),
              let manifest = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: [String: Any]] else {
            return .failed("没有可恢复的原始备份")
        }
        var n = 0
        for (rel, meta) in manifest {
            let dst = container.appendingPathComponent(rel)
            if (meta["present"] as? Bool) == true, let perms = meta["perms"] as? NSNumber {
                let bak = bdir.appendingPathComponent("files").appendingPathComponent(rel)
                if fm.fileExists(atPath: bak.path) {
                    if fm.fileExists(atPath: dst.path) { try? fm.removeItem(at: dst) }
                    try fm.createDirectory(at: dst.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try fm.copyItem(at: bak, to: dst)
                    try? fm.setAttributes([.posixPermissions: perms], ofItemAtPath: dst.path)
                    n += 1
                }
            } else {
                try? fm.removeItem(at: dst)
            }
        }
        return .success(count: n, elapsed: Date().timeIntervalSince(t0))
    }

    /// 导出选中的预设包到 App 文档目录，方便用「文件」App 拿走
    static func exportToDocuments(_ item: PresetItem) throws -> URL {
        let fm = FileManager.default
        guard let src = Bundle.main.url(forResource: "Presets", withExtension: nil)?
            .appendingPathComponent(item.fileName) else { throw NSError(domain: "preset", code: 1) }
        let dst = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(item.fileName)
        try? fm.removeItem(at: dst)
        try fm.copyItem(at: src, to: dst)
        return dst
    }
}

// MARK: - ZIP 读（系统 unzip）
enum Archive {
    static func unzip(_ zip: URL, into dir: URL) throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        p.arguments = ["-o", "-q", zip.path, "-d", dir.path]
        try p.run()
        p.waitUntilExit()
        if p.terminationStatus != 0 {
            throw NSError(domain: "unzip", code: Int(p.terminationStatus),
                          userInfo: [NSLocalizedDescriptionKey: "解包失败（\(p.terminationStatus)）"])
        }
    }

    static func relativeFiles(root: URL) -> [String] {
        let base = root.standardizedFileURL.path
        var out: [String] = []
        guard let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey]) else { return out }
        for case let u as URL in e {
            if (try? u.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
                out.append(String(u.standardizedFileURL.path.dropFirst(base.count + 1)))
            }
        }
        return out
    }
}

enum RemotePairing {
    static func resolveContainer(bundleID: String) throws -> URL? { nil }
}
