import AppKit

let icon = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024,
                            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: icon)
let ink = NSColor(srgbRed: 0.10, green: 0.26, blue: 0.60, alpha: 1)
let porcelain = NSColor(srgbRed: 0.93, green: 0.96, blue: 1, alpha: 1)
let base = NSBezierPath(roundedRect: NSRect(x: 92, y: 92, width: 840, height: 840), xRadius: 182, yRadius: 182)
ink.setFill()
base.fill()

func rectangle(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: radius, yRadius: radius)
}

porcelain.setFill()
rectangle(224, 320, 392, 300, radius: 61).fill()
ink.setFill()
for row in 0..<3 {
    for column in 0..<4 where row > 0 || column != 1 && column != 2 {
        rectangle(CGFloat(271 + column * 73), CGFloat(369 + row * 74), 49, 45, radius: 9).fill()
    }
}
rectangle(344, 369, 122, 45, radius: 9).fill()

porcelain.setFill()
rectangle(664, 321, 137, 299, radius: 67).fill()
ink.setFill()
rectangle(722, 518, 21, 65, radius: 10).fill()
NSGraphicsContext.restoreGraphicsState()
try icon.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "Resources/AppIcon.png"))
