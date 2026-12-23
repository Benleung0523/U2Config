// 畫出 app 圖示(1024×1024 PNG)。用法:swift make-icon.swift icon-1024.png
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon-1024.png"
let S: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(S), pixelsHigh: Int(S), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

// 底板:macOS 圖示的圓角方塊(824pt,四周留邊),深紫到靛藍漸層
let plate = CGRect(x: 100, y: 100, width: 824, height: 824)
let platePath = CGPath(roundedRect: plate, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0, 0, 0, 0.35))
ctx.addPath(platePath); ctx.setFillColor(rgb(40, 30, 90)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState()
ctx.addPath(platePath); ctx.clip()
let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                      colors: [rgb(124, 92, 255), rgb(52, 36, 128), rgb(24, 18, 60)] as CFArray,
                      locations: [0, 0.6, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
// 上方一抹柔光
let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                      colors: [rgb(255, 255, 255, 0.22), rgb(255, 255, 255, 0)] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 900), startRadius: 0,
                       endCenter: CGPoint(x: 512, y: 900), endRadius: 560, options: [])
ctx.restoreGState()

// 手掣外形:左右對稱,先畫右半再鏡射
let cx: CGFloat = 512
func half(_ p: CGMutablePath, _ sx: CGFloat) {
    func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: cx + sx * x, y: y) }
    p.addLine(to: pt(150, 668))
    p.addCurve(to: pt(292, 560), control1: pt(240, 668), control2: pt(276, 624))
    p.addCurve(to: pt(322, 372), control1: pt(310, 500), control2: pt(326, 430))
    p.addCurve(to: pt(262, 312), control1: pt(320, 330), control2: pt(292, 308))
    p.addCurve(to: pt(164, 388), control1: pt(218, 316), control2: pt(200, 366))
    p.addCurve(to: pt(0, 404), control1: pt(128, 404), control2: pt(60, 404))
}
let body = CGMutablePath()
body.move(to: CGPoint(x: cx, y: 668))
half(body, 1)
let left = CGMutablePath()
left.move(to: CGPoint(x: cx, y: 668))
half(left, -1)
body.addPath(left)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: rgb(10, 5, 40, 0.55))
ctx.addPath(body); ctx.setFillColor(rgb(250, 250, 255)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState()
ctx.addPath(body); ctx.clip()
let bodyGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                          colors: [rgb(255, 255, 255), rgb(222, 220, 240)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bodyGrad, start: CGPoint(x: 512, y: 668), end: CGPoint(x: 512, y: 312), options: [])
ctx.restoreGState()

let ink = rgb(44, 32, 104)
func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: CGColor) {
    ctx.setFillColor(c); ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
}
func ring(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ w: CGFloat, _ c: CGColor) {
    ctx.setStrokeColor(c); ctx.setLineWidth(w)
    ctx.strokeEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
}
// 左搖桿(上)、右搖桿(下),外圈是發光的燈環
for (x, y) in [(cx - 170, CGFloat(574)), (cx + 78, CGFloat(476))] {
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 18, color: rgb(124, 92, 255, 0.9))
    ring(x, y, 50, 9, rgb(124, 92, 255))
    ctx.restoreGState()
    circle(x, y, 38, ink)
    circle(x, y, 20, rgb(84, 66, 170))
}
// 十字鍵
ctx.setFillColor(ink)
let dx = cx - 78, dy: CGFloat = 476
ctx.addPath(CGPath(roundedRect: CGRect(x: dx - 17, y: dy - 48, width: 34, height: 96), cornerWidth: 9, cornerHeight: 9, transform: nil))
ctx.addPath(CGPath(roundedRect: CGRect(x: dx - 48, y: dy - 17, width: 96, height: 34), cornerWidth: 9, cornerHeight: 9, transform: nil))
ctx.fillPath()
// 四個面鍵
let bx = cx + 172, by: CGFloat = 574
for (ox, oy) in [(0, 40), (0, -40), (-40, 0), (40, 0)] as [(CGFloat, CGFloat)] {
    circle(bx + ox, by + oy, 19, ink)
}
// 中間的小鍵
circle(cx - 34, 606, 9, ink); circle(cx + 34, 606, 9, ink)
ctx.addPath(CGPath(roundedRect: CGRect(x: cx - 22, y: 556, width: 44, height: 16), cornerWidth: 8, cornerHeight: 8, transform: nil))
ctx.setFillColor(rgb(124, 92, 255)); ctx.fillPath()

try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
