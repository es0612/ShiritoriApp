// アイコンを描く（外の画像生成サービスは使わない）。
// 使い方: swift scripts/design/draw-icon.swift <出力フォルダ>
// 出力: AppIcon.png（通常）・AppIcon 1.png（ダーク）・AppIcon 2.png（色合い）。どれも 1024px
//
// 形: 2 枚のことばのカードが斜めに重なり、前のカードのおしりの丸と、次のカードのあたまの丸が同じ色。
// アプリの中の「ひだまり」（クリームの地・こげ茶の字・オレンジ）に色を合わせる
import AppKit
import CoreText

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let size: CGFloat = 1024

struct Palette { let bg: NSColor; let card: NSColor; let ink: NSColor; let accent: NSColor; let border: NSColor }
func rgb(_ r: Int, _ g: Int, _ b: Int) -> NSColor { NSColor(srgbRed: CGFloat(r)/255, green: CGFloat(g)/255, blue: CGFloat(b)/255, alpha: 1) }
let light = Palette(bg: rgb(255, 246, 224), card: .white, ink: rgb(74, 59, 41), accent: rgb(217, 97, 0), border: rgb(240, 200, 160))
let dark = Palette(bg: rgb(43, 33, 24), card: rgb(70, 56, 42), ink: rgb(255, 238, 214), accent: rgb(242, 128, 30), border: rgb(110, 86, 62))
let tinted = Palette(bg: rgb(0, 0, 0), card: rgb(60, 60, 60), ink: rgb(255, 255, 255), accent: rgb(200, 200, 200), border: rgb(90, 90, 90))

func font(_ px: CGFloat) -> NSFont {
    NSFont(name: "HiraMaruProN-W4", size: px) ?? NSFont.boldSystemFont(ofSize: px)
}

func drawText(_ s: String, _ px: CGFloat, _ color: NSColor, center: CGPoint) {
    let attr = NSAttributedString(string: s, attributes: [.font: font(px), .foregroundColor: color, .strokeColor: color, .strokeWidth: -3.0])
    let b = attr.size()
    attr.draw(at: CGPoint(x: center.x - b.width / 2, y: center.y - b.height / 2))
}

func card(_ rect: CGRect, angle: CGFloat, p: Palette, left: (String, Bool), right: (String, Bool)) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.translateBy(x: rect.midX, y: rect.midY)
    ctx.rotate(by: angle * .pi / 180)
    let r = CGRect(x: -rect.width / 2, y: -rect.height / 2, width: rect.width, height: rect.height)
    let path = NSBezierPath(roundedRect: r, xRadius: 70, yRadius: 70)
    NSGraphicsContext.current!.cgContext.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: NSColor.black.withAlphaComponent(0.18).cgColor)
    p.card.setFill(); path.fill()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    p.border.setStroke(); path.lineWidth = 12; path.stroke()
    let slots: [(String, Bool, CGFloat)] = [(left.0, left.1, -rect.width / 4.3), (right.0, right.1, rect.width / 4.3)]
    for (s, ringed, x) in slots {
        let c = CGPoint(x: x, y: 0)
        if ringed {
            p.accent.setFill()
            NSBezierPath(ovalIn: CGRect(x: c.x - 125, y: c.y - 125, width: 250, height: 250)).fill()
            drawText(s, 190, .white, center: CGPoint(x: c.x, y: c.y + 6))
        } else {
            drawText(s, 190, p.ink, center: CGPoint(x: c.x, y: c.y + 6))
        }
    }
    ctx.restoreGState()
}

func render(_ p: Palette, _ name: String) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    p.bg.setFill(); CGRect(x: 0, y: 0, width: size, height: size).fill()
    // 上のカード「しり」（おしりの「り」に丸）、下のカード「りす」（あたまの「り」に丸）
    card(CGRect(x: 70, y: 560, width: 640, height: 330), angle: 6, p: p, left: ("し", false), right: ("り", true))
    card(CGRect(x: 314, y: 150, width: 640, height: 330), angle: -6, p: p, left: ("り", true), right: ("す", false))
    NSGraphicsContext.restoreGraphicsState()
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: out).appendingPathComponent(name))
    print("wrote", name)
}

render(light, "AppIcon.png")
render(dark, "AppIcon 1.png")
render(tinted, "AppIcon 2.png")
