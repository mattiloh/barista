import AppKit

/// Menu bar mug that works like a battery icon: a full mug is always 8 hours.
enum MugIcon {
    /// `level` is 0...1 while keeping awake, or nil when off (empty mug, no steam).
    static func image(level: Double?) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            draw(level: level, in: context)
            return true
        }
        image.isTemplate = true // follows light and dark menu bars
        image.accessibilityDescription = level == nil ? "Barista: off" : "Barista: keeping awake"
        return image
    }

    private static func draw(level: Double?, in context: CGContext) {
        let line: CGFloat = 1.4
        let body = CGRect(x: 1.75, y: 1.5, width: 10.5, height: 10.5)
        context.setLineWidth(line)
        context.setLineCap(.round)

        context.addPath(mugShape(body, top: 1, bottom: 3.25))
        context.strokePath()

        let handleRadius: CGFloat = 2.6
        let handle = CGPoint(x: 13.2, y: 7)
        context.move(to: CGPoint(x: body.maxX, y: handle.y + handleRadius))
        context.addArc(center: handle, radius: handleRadius, startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: true)
        context.addLine(to: CGPoint(x: body.maxX, y: handle.y - handleRadius))
        context.strokePath()

        guard let level else { return }

        // Coffee, with a gap to the mug wall. Always leave a last sip while the session runs.
        let inside = body.insetBy(dx: line / 2 + 1, dy: line / 2 + 1)
        let height = max(1, inside.height * min(max(level, 0), 1))
        context.saveGState()
        context.addPath(mugShape(inside, top: 0.4, bottom: 1.8))
        context.clip()
        context.fill(CGRect(x: inside.minX, y: inside.minY, width: inside.width, height: height))
        context.restoreGState()

        context.setLineWidth(1.2)
        for x in [body.midX - 2.2, body.midX + 2.2] {
            context.move(to: CGPoint(x: x, y: 14))
            context.addCurve(to: CGPoint(x: x, y: 17.2),
                             control1: CGPoint(x: x + 1.5, y: 15.1), control2: CGPoint(x: x - 1.5, y: 16.1))
        }
        context.strokePath()
    }

    private static func mugShape(_ rect: CGRect, top: CGFloat, bottom: CGFloat) -> CGPath {
        let path = CGMutablePath()
        let topLeft = CGPoint(x: rect.minX, y: rect.maxY), topRight = CGPoint(x: rect.maxX, y: rect.maxY)
        let bottomLeft = CGPoint(x: rect.minX, y: rect.minY), bottomRight = CGPoint(x: rect.maxX, y: rect.minY)
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addArc(tangent1End: topRight, tangent2End: bottomRight, radius: top)
        path.addArc(tangent1End: bottomRight, tangent2End: bottomLeft, radius: bottom)
        path.addArc(tangent1End: bottomLeft, tangent2End: topLeft, radius: bottom)
        path.addArc(tangent1End: topLeft, tangent2End: topRight, radius: top)
        path.closeSubpath()
        return path
    }
}
