// Renders the app icon (the menu bar mug on a coffee-colored tile) into an .iconset folder.
import AppKit

@main
enum AppIcon {
    static func main() throws {
        let folder = URL(fileURLWithPath: CommandLine.arguments[1])
        for points in [16, 32, 128, 256, 512] {
            try write(pixels: points, to: folder.appendingPathComponent("icon_\(points)x\(points).png"))
            try write(pixels: points * 2, to: folder.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
        }
    }

    private static func write(pixels: Int, to url: URL) throws {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)

        // Apple's icon grid: an 824 pt rounded tile centered on a 1024 pt canvas.
        context.saveGState()
        context.addPath(CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                               cornerWidth: 185, cornerHeight: 185, transform: nil))
        context.clip()
        let colors = [CGColor(srgbRed: 0.64, green: 0.42, blue: 0.27, alpha: 1),
                      CGColor(srgbRed: 0.33, green: 0.19, blue: 0.12, alpha: 1)]
        let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 1])!
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: 100), options: [])
        context.restoreGState()

        let cream = CGColor(srgbRed: 1, green: 0.97, blue: 0.92, alpha: 1)
        context.setFillColor(cream)
        context.setStrokeColor(cream)
        let scale: CGFloat = 31
        context.translateBy(x: 512 - 8.8 * scale, y: 512 - 9.2 * scale) // the mug's visual center
        context.scaleBy(x: scale, y: scale)
        MugIcon.draw(level: 0.75, in: context)

        let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
        try png.write(to: url)
    }
}
