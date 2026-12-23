// 說明裡的手掣標註圖:形狀和標籤來自 manual/diagrams.py,這裡只負責畫。
import SwiftUI

struct Diagram: Decodable {
    struct Shape: Decodable {
        let k: String
        let p: [Double]
        let id: String?
        let smooth: Bool?
        let t: String?
        let fs: Double?
        let style: String?
    }
    struct Pin: Decodable {
        let id: String
        let label: String
        let side: String
        let path: [Double]
        let parts: [String]
    }
    let w: Double
    let h: Double
    let pad: [Double]            // 左、上、右、下:留給標籤的空位
    let shapes: [Shape]
    let pins: [Pin]
    let lit: [String]            // 一直亮著的形狀(其他章節用來指出某幾個鍵)

    /// 只標幾個鍵的「位置提示圖」畫小一點
    var maxWidth: Double { lit.isEmpty ? 720 : 540 }
    /// 一般內容寬度下的長寬比(左右留白是固定點數,所以只是大約;畫的時候會置中)
    var nominalAspect: Double {
        let width = min(640.0, maxWidth)
        return width / ((width - pad[0] - pad[2]) / w * (h + pad[1] + pad[3]))
    }
}

struct DiagramView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.colorScheme) var scheme
    let diagram: Diagram

    private static let labelSize: CGFloat = 12.5
    /// 同一張圖在不同章節出現時,懸停狀態不要互相影響
    private var key: String { "\(diagram.pins.map(\.id).joined(separator: ","))|\(diagram.shapes.count)" }

    var body: some View {
        GeometryReader { geo in
            let scale = min((geo.size.width - diagram.pad[0] - diagram.pad[2]) / diagram.w,
                            geo.size.height / (diagram.h + diagram.pad[1] + diagram.pad[3]))
            let origin = CGPoint(x: (geo.size.width - diagram.w * scale) / 2, y: diagram.pad[1] * scale)
            Canvas { ctx, _ in draw(&ctx, Frame(s: scale, o: origin)) }
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let at):
                        let hit = pin(at: at, scale: Frame(s: scale, o: origin)).map { "\(key)/\($0.id)" }
                        if model.hoverPin != hit { model.hoverPin = hit }
                    case .ended:
                        if model.hoverPin != nil { model.hoverPin = nil }
                    }
                }
        }
        .aspectRatio(diagram.nominalAspect, contentMode: .fit)
        .frame(maxWidth: diagram.maxWidth)
        .frame(maxWidth: .infinity)
    }

    private var hovered: Diagram.Pin? {
        guard let h = model.hoverPin, h.hasPrefix(key + "/") else { return nil }
        return diagram.pins.first { $0.id == h.dropFirst(key.count + 1) }
    }

    /// 邏輯座標 → 畫面座標:縮放倍數和原點
    struct Frame {
        let s: CGFloat
        let o: CGPoint
        static func * (v: Double, f: Frame) -> CGFloat { CGFloat(v) * f.s }
    }

    private func point(_ x: Double, _ y: Double, _ f: Frame) -> CGPoint {
        CGPoint(x: f.o.x + x * f.s, y: f.o.y + y * f.s)
    }

    private func points(_ p: [Double], _ s: Frame) -> [CGPoint] {
        stride(from: 0, to: p.count - 1, by: 2).map { point(p[$0], p[$0 + 1], s) }
    }

    /// 標籤文字佔的範圍(大約),用來判斷游標是否指著它
    private func labelRect(_ pin: Diagram.Pin, _ s: Frame) -> CGRect {
        let a = point(pin.path[0], pin.path[1], s)
        let w = CGFloat(pin.label.count) * Self.labelSize + 10, h = Self.labelSize + 10
        switch pin.side {
        case "l": return CGRect(x: a.x - w - 4, y: a.y - h / 2, width: w + 4, height: h)
        case "r": return CGRect(x: a.x, y: a.y - h / 2, width: w + 4, height: h)
        case "t": return CGRect(x: a.x - w / 2, y: a.y - h - 2, width: w, height: h + 2)
        default: return CGRect(x: a.x - w / 2, y: a.y, width: w, height: h + 2)
        }
    }

    private func pin(at p: CGPoint, scale s: Frame) -> Diagram.Pin? {
        if let byLabel = diagram.pins.first(where: { labelRect($0, s).contains(p) }) { return byLabel }
        return diagram.pins.first { pin in
            let n = pin.path.count
            let t = point(pin.path[n - 2], pin.path[n - 1], s)
            return hypot(t.x - p.x, t.y - p.y) < 13 * s.s
        }
    }

    /// 平滑的折線/多邊形:以各邊中點為端點、原來的點為控制點(和 Tk 的 smooth 相同)
    private func smoothPath(_ pts: [CGPoint], closed: Bool) -> Path {
        var path = Path()
        guard pts.count > 2 else { return path }
        func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        if closed {
            path.move(to: mid(pts[pts.count - 1], pts[0]))
            for i in 0..<pts.count {
                path.addQuadCurve(to: mid(pts[i], pts[(i + 1) % pts.count]), control: pts[i])
            }
            path.closeSubpath()
        } else {
            path.move(to: pts[0])
            for i in 1..<(pts.count - 1) {
                path.addQuadCurve(to: i == pts.count - 2 ? pts[i + 1] : mid(pts[i], pts[i + 1]), control: pts[i])
            }
        }
        return path
    }

    private func draw(_ ctx: inout GraphicsContext, _ f: Frame) {
        let dark = scheme == .dark
        let ink = dark ? Color(white: 0.9) : Color(white: 0.2)
        let bodyFill = dark ? Color(white: 0.2) : Color.white
        let partFill = dark ? Color(white: 0.27) : Color(white: 0.955)
        let muted = Color.secondary
        let accent = Color.accentColor
        let hot = Set(diagram.lit).union(hovered?.parts ?? [])
        let s = f.s
        let lineWidth = max(1, 1.3 * s)

        for shape in diagram.shapes {
            let isHot = shape.id.map(hot.contains) ?? false
            var path = Path()
            switch shape.k {
            case "poly": path = smoothPath(points(shape.p, f), closed: true)
            case "line": path = smoothPath(points(shape.p, f), closed: false)
            case "circle":
                let c = point(shape.p[0], shape.p[1], f), r = shape.p[2] * s
                path = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            case "rrect":
                let a = point(shape.p[0], shape.p[1], f), b = point(shape.p[2], shape.p[3], f)
                path = Path(roundedRect: CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y),
                            cornerRadius: shape.p[4] * s, style: .continuous)
            case "text":
                let color = shape.style == "muted" ? muted : ink
                ctx.draw(Text(shape.t ?? "").font(.system(size: (shape.fs ?? 9) * s, weight: .semibold, design: .rounded))
                    .foregroundColor(color), at: point(shape.p[0], shape.p[1], f))
                continue
            default: continue
            }
            switch shape.style {
            case "body":
                ctx.fill(path, with: .color(bodyFill))
                ctx.stroke(path, with: .color(ink), lineWidth: lineWidth * 1.25)
            case "ink":
                ctx.fill(path, with: .color(ink))
            case "detail":
                ctx.stroke(path, with: .color(ink.opacity(0.35)), lineWidth: lineWidth * 0.8)
            case "ring":
                ctx.stroke(path, with: .color(isHot ? accent : ink.opacity(0.28)), lineWidth: (isHot ? 5 : 4) * s)
            case "led":
                ctx.fill(path, with: .color(isHot ? accent : ink.opacity(0.55)))
                if isHot { ctx.stroke(path, with: .color(accent.opacity(0.35)), lineWidth: 5 * s) }
            default:
                ctx.fill(path, with: .color(isHot ? accent.opacity(dark ? 0.55 : 0.32) : partFill))
                ctx.stroke(path, with: .color(isHot ? accent : ink), lineWidth: isHot ? lineWidth * 1.5 : lineWidth)
            }
        }

        for pin in diagram.pins {
            let isHot = pin.id == hovered?.id
            let pts = points(pin.path, f)
            var leader = Path()
            leader.addLines(pts)
            ctx.stroke(leader, with: .color(accent.opacity(isHot ? 1 : 0.75)),
                       style: StrokeStyle(lineWidth: isHot ? 1.8 : 1.1, lineCap: .round, lineJoin: .round))
            if let end = pts.last {
                let r: CGFloat = isHot ? 3.6 : 2.8
                ctx.fill(Path(ellipseIn: CGRect(x: end.x - r, y: end.y - r, width: 2 * r, height: 2 * r)), with: .color(accent))
            }
            let anchor: UnitPoint = pin.side == "l" ? .trailing : pin.side == "r" ? .leading : pin.side == "t" ? .bottom : .top
            let gap: CGFloat = 5
            let at = CGPoint(x: pts[0].x + (pin.side == "l" ? -gap : pin.side == "r" ? gap : 0),
                             y: pts[0].y + (pin.side == "t" ? -gap + 2 : pin.side == "b" ? gap - 2 : 0))
            ctx.draw(Text(pin.label).font(.system(size: Self.labelSize, weight: isHot ? .bold : .medium))
                .foregroundColor(isHot ? accent : .primary), at: at, anchor: anchor)
        }
    }
}
