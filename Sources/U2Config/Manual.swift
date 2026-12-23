// 內嵌的手掣使用說明:資料模型和各種區塊的顯示。內容在 manual/manual.json。
import SwiftUI

struct Manual: Decodable {
    let title: String
    let subtitle: String
    let sections: [ManualSection]
    let sources: [String]

    static let shared: Manual = {
        // 內容是編譯時嵌入的,解不開就是打包出錯
        try! JSONDecoder().decode(Manual.self, from: Data(manualJSON.utf8))
    }()
}

struct ManualSection: Decodable, Identifiable, Hashable {
    let id: String
    let icon: String
    let title: String
    let summary: String
    let blocks: [ManualBlock]

    static func == (a: ManualSection, b: ManualSection) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct ComboStep: Decodable {
    let k: String
    let how: String?
}

struct ComboRow: Decodable {
    let seq: [ComboStep]
    let does: String
}

struct ManualBlock: Decodable {
    let type: String
    let title: String?
    let text: String?
    let style: String?
    let items: [String]
    let combos: [ComboRow]
    let table: [[String]]
    let diagram: Diagram?

    enum Keys: String, CodingKey { case type, title, text, style, items, rows }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        type = try c.decode(String.self, forKey: .type)
        title = try c.decodeIfPresent(String.self, forKey: .title)
        text = try c.decodeIfPresent(String.self, forKey: .text)
        style = try c.decodeIfPresent(String.self, forKey: .style)
        items = try c.decodeIfPresent([String].self, forKey: .items) ?? []
        // rows 在「組合鍵」和「表格」兩種區塊裡形狀不同
        combos = type == "combos" ? try c.decode([ComboRow].self, forKey: .rows) : []
        table = type == "table" ? try c.decode([[String]].self, forKey: .rows) : []
        diagram = type == "diagram" ? try Diagram(from: decoder) : nil
    }

    /// 搜尋用:這個區塊裡的所有文字
    var searchText: String {
        ([title ?? "", text ?? ""] + items + table.flatMap { $0 } + (diagram?.pins.map(\.label) ?? [])
            + combos.flatMap { $0.seq.flatMap { [$0.k, $0.how ?? ""] } + [$0.does] }).joined(separator: " ")
    }
}

// MARK: 顯示

/// 一個按鍵的樣子
struct Keycap: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .padding(.horizontal, 9)
            .frame(minWidth: 30, minHeight: 28)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.18), radius: 0.5, x: 0, y: 1.5)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.22), lineWidth: 1)
            )
    }
}

/// 一串按鍵:鍵帽下面寫怎樣按,中間用 + 連起來
struct ComboSequence: View {
    let seq: [ComboStep]

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            ForEach(Array(seq.enumerated()), id: \.offset) { i, step in
                if i > 0 {
                    Text("+").foregroundStyle(.secondary).frame(height: 28)
                }
                VStack(spacing: 3) {
                    Keycap(text: step.k)
                    if let how = step.how {
                        Text(how).font(.caption2).foregroundStyle(.secondary).fixedSize()
                    }
                }
            }
        }
    }
}

struct ManualCard<Content: View>: View {
    let title: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Text(title).font(.headline)
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.045)))
    }
}

struct ManualBlockView: View {
    let block: ManualBlock

    var body: some View {
        switch block.type {
        case "combos":
            ManualCard(title: block.title) {
                Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 18, verticalSpacing: 14) {
                    ForEach(Array(block.combos.enumerated()), id: \.offset) { i, row in
                        if i > 0 { Divider().gridCellUnsizedAxes(.horizontal) }
                        GridRow(alignment: .top) {
                            ComboSequence(seq: row.seq)
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Image(systemName: "arrow.right").foregroundStyle(.tertiary)
                                Text(row.does).fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(minHeight: 28)
                        }
                    }
                }
            }
        case "table":
            ManualCard(title: block.title) {
                Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 18, verticalSpacing: 9) {
                    ForEach(Array(block.table.enumerated()), id: \.offset) { i, row in
                        if i > 0 { Divider().gridCellUnsizedAxes(.horizontal) }
                        GridRow {
                            Text(row.first ?? "").fontWeight(.medium).fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: 220, alignment: .leading)
                            Text(row.count > 1 ? row[1] : "").foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        case "steps":
            ManualCard(title: block.title) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(block.items.enumerated()), id: \.offset) { i, item in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(i + 1)")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(Color.accentColor))
                            Text(item).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        case "bullets":
            ManualCard(title: block.title) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(block.items.enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Circle().fill(Color.secondary).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0.height + 3 }
                            Text(item).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        case "note":
            let warn = block.style == "warn"
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: warn ? "exclamationmark.triangle.fill" : "info.circle.fill")
                    .foregroundStyle(warn ? Color.orange : Color.accentColor)
                Text(block.text ?? "").fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill((warn ? Color.orange : Color.accentColor).opacity(0.12)))
        case "diagram":
            if let diagram = block.diagram {
                ManualCard(title: block.title) {
                    DiagramView(diagram: diagram)
                    if let text = block.text {
                        Text(text).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        default:
            EmptyView()
        }
    }
}

struct ManualSectionView: View {
    let section: ManualSection

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    Image(systemName: section.icon)
                        .font(.system(size: 24))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.accentColor))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(section.title).font(.title2.bold())
                        Text(section.summary).foregroundStyle(.secondary)
                    }
                }
                .padding(.bottom, 4)
                ForEach(Array(section.blocks.enumerated()), id: \.offset) { _, block in
                    ManualBlockView(block: block)
                }
                if section.id == Manual.shared.sections.last?.id || section.id == "quick" {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("資料來源").font(.caption.bold())
                        ForEach(Manual.shared.sources, id: \.self) { Text($0).font(.caption) }
                    }
                    .foregroundStyle(.secondary)
                    .padding(.top, 6)
                }
            }
            .padding(24)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(nsColor: .textBackgroundColor))
    }
}

/// 搜尋結果:所有章節裡含關鍵字的區塊
struct ManualSearchView: View {
    let query: String
    let open: (ManualSection) -> Void

    var body: some View {
        let q = query.lowercased()
        let hits: [(ManualSection, [ManualBlock])] = Manual.shared.sections.compactMap { s in
            let blocks = s.blocks.filter { $0.searchText.lowercased().contains(q) }
            if blocks.isEmpty && !s.title.lowercased().contains(q) { return nil }
            return (s, blocks.isEmpty ? s.blocks : blocks)
        }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(hits.isEmpty ? "說明裡找不到「\(query)」" : "「\(query)」的搜尋結果").font(.title2.bold())
                ForEach(hits, id: \.0.id) { section, blocks in
                    Button { open(section) } label: {
                        Label(section.title, systemImage: section.icon).font(.headline)
                    }
                    .buttonStyle(.link)
                    .padding(.top, 6)
                    ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                        ManualBlockView(block: block)
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(nsColor: .textBackgroundColor))
    }
}
