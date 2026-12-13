import SwiftUI
import Foundation

// MARK: - 全局状态（无卡密、无鉴权、纯本地工具）
@MainActor
final class AppState: ObservableObject {
    @Published var presets: [PresetItem] = []
    @Published var selected: String?
    @Published var isApplying = false
    @Published var statusMessage = ""
    @Published var peekFiles: [PresetFile] = []
    @Published var showPeek = false
    @Published var showFilePicker = false
    @Published var importedURL: URL?

    let configVersion = "冰雪阿勒泰 11.11"
    /// 只用本地，不联网
    var machineCode: String { "LOCAL" }

    init() { reload() }

    func reload() {
        presets = PresetEngine.scanBundledPresets()
        if selected == nil { selected = presets.first?.id }
    }

    func applySelected(bundleID: String) {
        guard let id = selected,
              let item = presets.first(where: { $0.id == id }) else {
            statusMessage = "请先选择一个配置"
            return
        }
        isApplying = true
        statusMessage = "正在应用「\(item.title)」…"

        Task.detached { [item, bundleID] in
            do {
                guard let src = Bundle.main.url(forResource: "Presets", withExtension: nil)?
                    .appendingPathComponent(item.fileName) else {
                    throw NSError(domain: "preset", code: 1,
                                  userInfo: [NSLocalizedDescriptionKey: "找不到内置预设文件"])
                }
                let container = try ContainerLocator.resolve(bundleID: bundleID)
                let out = try PresetEngine.apply(preset: src, container: container)
                await MainActor.run {
                    switch out {
                    case .success(let n, let t):
                        self.statusMessage = String(format: "配置应用成功 · 写入 %d 个文件 · %.2f 秒 · 重启游戏生效", n, t)
                    case .failed(let m):
                        self.statusMessage = "应用失败：\(m)"
                    }
                    self.isApplying = false
                }
            } catch {
                await MainActor.run {
                    self.statusMessage = "应用失败：\(error.localizedDescription)"
                    self.isApplying = false
                }
            }
        }
    }

    func applyImported(bundleID: String) {
        guard let url = importedURL else { statusMessage = "请先从「文件」导入 .imazingapp"; return }
        isApplying = true
        statusMessage = "正在应用导入的配置…"
        Task.detached { [url, bundleID] in
            do {
                let container = try ContainerLocator.resolve(bundleID: bundleID)
                let out = try PresetEngine.apply(preset: url, container: container)
                await MainActor.run {
                    if case .success(let n, let t) = out {
                        self.statusMessage = String(format: "应用成功 · %d 个文件 · %.2f 秒", n, t)
                    } else if case .failed(let m) = out {
                        self.statusMessage = "应用失败：\(m)"
                    }
                    self.isApplying = false
                }
            } catch {
                await MainActor.run { self.statusMessage = "应用失败：\(error.localizedDescription)"; self.isApplying = false }
            }
        }
    }

    func peek(_ item: PresetItem) {
        Task.detached { [item] in
            guard let url = Bundle.main.url(forResource: "Presets", withExtension: nil)?
                .appendingPathComponent(item.fileName) else { return }
            let files = (try? PresetEngine.listFiles(preset: url)) ?? []
            await MainActor.run {
                self.peekFiles = files
                self.showPeek = true
            }
        }
    }

    func restore(bundleID: String) {
        Task.detached { [bundleID] in
            do {
                let container = try ContainerLocator.resolve(bundleID: bundleID)
                let out = try PresetEngine.restore(container: container)
                await MainActor.run {
                    if case .success(let n, _) = out { self.statusMessage = "已恢复原始配置（\(n) 个文件）" }
                    else { self.statusMessage = "恢复失败：没有可用备份" }
                }
            } catch {
                await MainActor.run { self.statusMessage = "恢复失败：\(error.localizedDescription)" }
            }
        }
    }

    func export(_ item: PresetItem) {
        do {
            let u = try PresetEngine.exportToDocuments(item)
            statusMessage = "已导出到「文件 → 我的 iPhone → GameTool」：\(u.lastPathComponent)"
        } catch {
            statusMessage = "导出失败：\(error.localizedDescription)"
        }
    }
}

// MARK: - 主页
struct ContentView: View {
    @EnvironmentObject var state: AppState
    @State private var bundleID = ContainerLocator.pubg

    var body: some View {
        NavigationView {
            ZStack {
                Theme.pageBG.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        headerCard
                        presetSection
                        importRow
                        actionButtons
                        footer
                    }
                    .padding(16)
                }
            }
            .navigationTitle(bundleID == ContainerLocator.pubg ? "和平精英" : "三角洲行动")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        bundleID = bundleID == ContainerLocator.pubg ? ContainerLocator.dfm : ContainerLocator.pubg
                    } label: {
                        Label(bundleID == ContainerLocator.pubg ? "切换三角洲" : "切换和平精英",
                              systemImage: "arrow.left.arrow.right")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { state.reload() } label: { Image(systemName: "arrow.triangle.2.circlepath") }
                }
            }
            .sheet(isPresented: $state.showPeek) {
                PeekView(files: state.peekFiles)
            }
            .fileImporter(isPresented: $state.showFilePicker,
                          allowedContentTypes: [.data],
                          allowsMultipleSelection: false) { result in
                if case .success(let urls) = result, let u = urls.first {
                    _ = u.startAccessingSecurityScopedResource()
                    let dst = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                        .appendingPathComponent(u.lastPathComponent)
                    try? FileManager.default.removeItem(at: dst)
                    try? FileManager.default.copyItem(at: u, to: dst)
                    u.stopAccessingSecurityScopedResource()
                    state.importedURL = dst
                    state.statusMessage = "已导入：\(u.lastPathComponent)"
                }
            }
        }
    }

    private var headerCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundColor(Theme.ok).font(.title2)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("本地工具").font(.headline)
                    Text("无需卡密").font(.caption2.bold())
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(Theme.ok))
                        .foregroundColor(.white)
                }
                Text("内置 \(state.presets.count) 个配置 · 版本 \(state.configVersion)")
                    .font(.caption).foregroundColor(Theme.subtitle)
            }
            Spacer()
        }
        .appCard().padding(16)
    }

    private var presetSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("选择配置", systemImage: "shippingbox.fill").font(.headline)
            Text("当前配置文件版本：\(state.configVersion)")
                .font(.caption).foregroundColor(Theme.subtitle)

            ForEach(state.presets) { p in
                let on = state.selected == p.id
                Button { state.selected = p.id } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().stroke(Theme.border, lineWidth: 1.5).frame(width: 20, height: 20)
                            if on {
                                Circle().fill(Theme.ok).frame(width: 20, height: 20)
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold)).foregroundColor(.white)
                            }
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(p.title).font(.subheadline.weight(.semibold)).foregroundColor(.black)
                            if !p.subtitle.isEmpty {
                                Text(p.subtitle).font(.caption2).foregroundColor(Theme.subtitle)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Text("\(p.fileCount) 个文件 · \(ByteCountFormatter.string(fromByteCount: Int64(p.bytes), countStyle: .file))")
                                .font(.caption2).foregroundColor(Theme.subtitle.opacity(0.8))
                        }
                        Spacer()
                        Button { state.peek(p) } label: {
                            Image(systemName: "list.bullet.rectangle")
                                .font(.caption).foregroundColor(Theme.primary)
                        }
                        .buttonStyle(.plain)
                        if on { Text("已选择").font(.caption2).foregroundColor(Theme.ok) }
                    }
                    .padding(14).frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 14).fill(.white))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .stroke(on ? Theme.ok.opacity(0.6) : Theme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var importRow: some View {
        Button { state.showFilePicker = true } label: {
            HStack {
                Label("从「文件」选择配置文件", systemImage: "folder")
                Spacer()
                Text(state.importedURL?.lastPathComponent ?? ".imazingapp")
                    .font(.caption2).foregroundColor(Theme.subtitle).lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .appCard().padding(14)
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                if state.importedURL != nil { state.applyImported(bundleID: bundleID) }
                else { state.applySelected(bundleID: bundleID) }
            } label: {
                HStack {
                    if state.isApplying { ProgressView().tint(.white) }
                    Text(state.isApplying ? "正在应用…" : "立即应用")
                }
            }
            .buttonStyle(ProminentButtonStyle())
            .disabled(state.isApplying)

            Button { state.restore(bundleID: bundleID) } label: {
                Label("恢复原始配置", systemImage: "arrow.uturn.backward")
            }
            .buttonStyle(OutlinedButtonStyle())

            if let item = state.presets.first(where: { $0.id == state.selected }) {
                Button { state.export(item) } label: {
                    Label("导出这个 .imazingapp 到「文件」", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(OutlinedButtonStyle())
            }

            if !state.statusMessage.isEmpty {
                Text(state.statusMessage)
                    .font(.caption)
                    .foregroundColor(state.statusMessage.contains("失败") ? Theme.danger : Theme.subtitle)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var footer: some View {
        Text("App 版本 2.0 (1) · 本地构建").font(.caption2).foregroundColor(Theme.subtitle)
    }
}

// MARK: - 包内容预览
struct PeekView: View {
    let files: [PresetFile]
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            List(files) { f in
                VStack(alignment: .leading, spacing: 2) {
                    Text(f.path).font(.caption.monospaced())
                    Text(ByteCountFormatter.string(fromByteCount: Int64(f.size), countStyle: .file))
                        .font(.caption2).foregroundColor(.secondary)
                }
            }
            .navigationTitle("包内 \(files.count) 个文件")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

@main
struct GameToolApp: App {
    @StateObject var state = AppState()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(state) }
    }
}
