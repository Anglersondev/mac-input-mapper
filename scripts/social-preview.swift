import AppKit

let width = 1280
let height = 640
let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                             bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                             colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
let ink = NSColor(srgbRed: 0.08, green: 0.15, blue: 0.29, alpha: 1)
let accent = NSColor(srgbRed: 0.11, green: 0.29, blue: 0.65, alpha: 1)
NSColor(srgbRed: 0.94, green: 0.96, blue: 0.99, alpha: 1).setFill()
NSBezierPath(rect: NSRect(x: 0, y: 0, width: width, height: height)).fill()

func text(_ value: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ weight: NSFont.Weight, _ color: NSColor) {
    (value as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color,
    ])
}

let icon = NSImage(contentsOfFile: "Resources/AppIcon.png")!
icon.draw(in: NSRect(x: 57, y: 451, width: 105, height: 105))
text("Mac Input Mapper", 64, 353, 49, .bold, ink)
text("Free Mouse & Keyboard", 66, 288, 27, .semibold, ink)
text("Remapper for Mac", 66, 254, 27, .semibold, ink)
text("Global shortcuts · Special keys", 66, 178, 23, .medium, accent)
text("Free  ·  Lightweight  ·  Open Source", 66, 87, 17, .medium, ink)
let screenshot = NSImage(contentsOfFile: "docs/media/mouse.png")!
let frame = NSRect(x: 570, y: 79, width: 646, height: 462)
let outline = NSBezierPath(roundedRect: frame, xRadius: 11, yRadius: 11)
NSGraphicsContext.saveGraphicsState()
outline.addClip()
screenshot.draw(in: frame)
NSGraphicsContext.restoreGraphicsState()
NSColor(srgbRed: 0.75, green: 0.80, blue: 0.87, alpha: 1).setStroke()
outline.lineWidth = 1.3
outline.stroke()
NSGraphicsContext.restoreGraphicsState()
try image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/media/social-preview.png"))
