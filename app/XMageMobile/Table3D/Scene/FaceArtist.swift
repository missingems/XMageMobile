import UIKit

nonisolated enum FaceArtist {
    static func image(_ width: Int, _ height: Int, opaque: Bool = false, draw: (CGContext, CGRect) -> Void) -> CGImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = opaque
        format.preferredRange = .standard
        let size = CGSize(width: width, height: height)
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            draw(context.cgContext, CGRect(origin: .zero, size: size))
        }.cgImage
    }

    static func card(art: UIImage?, name: String, typeLine: String, colorKey: String) -> CGImage? {
        image(390, 544, opaque: true) { _, rect in
            TableColors.ink.setFill()
            UIRectFill(rect)
            if let art {
                art.draw(in: rect)
                return
            }
            TableColors.color(colorKey).setFill()
            UIBezierPath(roundedRect: rect.insetBy(dx: 16, dy: 16), cornerRadius: 18).fill()
            TableColors.paper.setFill()
            UIBezierPath(roundedRect: CGRect(x: 28, y: 30, width: 334, height: 118), cornerRadius: 12).fill()
            UIBezierPath(roundedRect: CGRect(x: 28, y: 408, width: 334, height: 104), cornerRadius: 12).fill()
            text(name, in: CGRect(x: 38, y: 38, width: 314, height: 102), font: "Rubik-Bold", size: 42, color: TableColors.ink)
            text(typeLine, in: CGRect(x: 38, y: 430, width: 314, height: 60), font: "Rubik-Bold", size: 30, color: TableColors.ink)
        }
    }

    static func token(art: UIImage?, name: String, colorKey: String) -> CGImage? {
        image(384, 320, opaque: true) { context, rect in
            TableColors.color(colorKey).setFill()
            UIRectFill(rect)
            let window = rect.insetBy(dx: 13, dy: 13)
            context.saveGState()
            UIBezierPath(roundedRect: window, cornerRadius: 28).addClip()
            picture(art, name: name, in: window)
            context.restoreGState()
        }
    }

    static func round(art: UIImage?, name: String, colorKey: String) -> CGImage? {
        image(320, 320, opaque: true) { context, rect in
            TableColors.gold.setFill()
            UIRectFill(rect)
            let window = rect.insetBy(dx: 14, dy: 14)
            context.saveGState()
            UIBezierPath(ovalIn: window).addClip()
            picture(art, name: name, in: window)
            context.restoreGState()
        }
    }

    static func tile(art: UIImage?, mana: [String], hasText: Bool) -> CGImage? {
        image(168, 200, opaque: true) { context, rect in
            TableColors.ivory.setFill()
            UIRectFill(rect)
            let face = rect.insetBy(dx: 11, dy: 11)
            let band: CGFloat = 80
            context.saveGState()
            UIBezierPath(roundedRect: face, cornerRadius: 16).addClip()
            let window = CGRect(x: face.minX, y: face.minY, width: face.width, height: face.height - band)
            TableColors.slate.setFill()
            UIRectFill(window)
            if let art { aspectFill(art, in: window) }
            let keys = mana.isEmpty ? ["c"] : mana
            let width = face.width / CGFloat(keys.count)
            for (index, key) in keys.enumerated() {
                let part = CGRect(x: face.minX + CGFloat(index) * width, y: face.maxY - band, width: width, height: band)
                (key == "c" ? TableColors.color("artifact") : TableColors.color(key)).setFill()
                UIRectFill(part)
                let side = min(58, width - 6)
                let symbol = ManaColor(rawValue: key.uppercased())?.symbol ?? "diamond.fill"
                let ink = key == "w" || key == "c" ? TableColors.ink : UIColor.white
                let glyph = UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 48, weight: .black))?
                    .withTintColor(ink, renderingMode: .alwaysOriginal)
                if let glyph {
                    let fit = side / max(glyph.size.width, glyph.size.height)
                    let size = CGSize(width: glyph.size.width * fit, height: glyph.size.height * fit)
                    glyph.draw(in: CGRect(x: part.midX - size.width / 2, y: part.midY - size.height / 2, width: size.width, height: size.height))
                }
            }
            context.restoreGState()
            if hasText {
                let dot = CGRect(x: face.maxX - 44, y: face.minY + 8, width: 36, height: 36)
                TableColors.ink.setFill()
                UIBezierPath(ovalIn: dot).fill()
                TableColors.gold.setFill()
                UIBezierPath(ovalIn: dot.insetBy(dx: 7, dy: 7)).fill()
            }
        }
    }

    static func felt() -> CGImage? {
        image(1280, 864, opaque: true) { context, rect in
            let colors = [UIColor(red: 0.176, green: 0.286, blue: 0.435, alpha: 1).cgColor, UIColor(red: 0.082, green: 0.145, blue: 0.239, alpha: 1).cgColor]
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 1]) else { return }
            context.scaleBy(x: 1, y: rect.height / rect.width)
            let centre = CGPoint(x: rect.midX, y: rect.width * 0.48)
            context.drawRadialGradient(gradient, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: rect.width * 0.62, options: .drawsAfterEndLocation)
            context.scaleBy(x: 1, y: rect.width / rect.height)
            var random = SeededRandom(UInt64(29))
            for _ in 0..<90_000 {
                let light = random.unit() > 0.5
                context.setFillColor(gray: light ? 1 : 0, alpha: 0.02 + random.unit() * 0.035)
                context.fill(CGRect(x: random.unit() * rect.width, y: random.unit() * rect.height, width: 1 + random.unit() * 2, height: 1))
            }
        }
    }

    static func mat(width: Int, height: Int, color: UIColor) -> CGImage? {
        image(width, height) { _, rect in
            let path = UIBezierPath(roundedRect: rect.insetBy(dx: 5, dy: 5), cornerRadius: 26)
            UIColor(red: 0.5, green: 0.68, blue: 1, alpha: 0.035).setFill()
            path.fill()
            color.withAlphaComponent(0.4).setStroke()
            path.lineWidth = 3
            path.stroke()
        }
    }

    private static func picture(_ art: UIImage?, name: String, in window: CGRect) {
        if let art {
            aspectFill(art, in: window)
        } else {
            TableColors.night.setFill()
            UIRectFill(window)
            text(name, in: window.insetBy(dx: 18, dy: 24), font: "Rubik-Bold", size: 44, color: TableColors.paper)
        }
    }

    static func rift() -> CGImage? {
        image(256, 256, opaque: true) { context, rect in
            let colors = [UIColor(red: 0.93, green: 0.82, blue: 1, alpha: 1).cgColor, UIColor(red: 0.5, green: 0.28, blue: 0.82, alpha: 1).cgColor,
                          UIColor(red: 0.12, green: 0.07, blue: 0.24, alpha: 1).cgColor]
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 0.3, 1]) else { return }
            let centre = CGPoint(x: rect.midX, y: rect.midY)
            context.drawRadialGradient(gradient, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: rect.width / 2, options: .drawsAfterEndLocation)
            context.setLineCap(.round)
            for arm in 0..<5 {
                let start = CGFloat(arm) / 5 * .pi * 2
                let path = UIBezierPath()
                path.move(to: centre)
                for step in 1...24 {
                    let t = CGFloat(step) / 24
                    let angle = start + t * 3.6
                    path.addLine(to: CGPoint(x: centre.x + cos(angle) * t * 108, y: centre.y + sin(angle) * t * 108))
                }
                UIColor(red: 0.82, green: 0.66, blue: 1, alpha: 0.7).setStroke()
                path.lineWidth = 7
                path.stroke()
            }
        }
    }

    static func badge(size: CGSize, text value: String, fill: UIColor) -> CGImage? {
        image(Int(size.width), Int(size.height)) { _, rect in
            let path = UIBezierPath(roundedRect: rect.insetBy(dx: 5, dy: 5), cornerRadius: min(34, rect.height / 2 - 5))
            fill.setFill()
            path.fill()
            UIColor.white.withAlphaComponent(0.75).setStroke()
            path.lineWidth = 5
            path.stroke()
            text(value, in: rect.insetBy(dx: 12, dy: 4), font: "Rubik-Bold", size: rect.height * 0.68, color: .white)
        }
    }

    static func glyph(_ value: String, size: CGFloat, color: UIColor) -> CGImage? {
        image(128, 128) { _, rect in
            text(value, in: rect, font: "Rubik-Bold", size: size, color: color, outline: true)
        }
    }

    static func softShape(_ width: Int, _ height: Int, inset: CGFloat, radius: CGFloat, blur: CGFloat, color: UIColor, hollow: Bool) -> CGImage? {
        image(width, height) { context, rect in
            let shape = UIBezierPath(roundedRect: rect.insetBy(dx: inset, dy: inset), cornerRadius: radius)
            context.saveGState()
            context.setShadow(offset: CGSize(width: 0, height: 4000), blur: blur, color: color.cgColor)
            shape.apply(CGAffineTransform(translationX: 0, y: -4000))
            UIColor.black.setFill()
            shape.fill()
            context.restoreGState()
            if hollow {
                shape.apply(CGAffineTransform(translationX: 0, y: 4000))
                color.setStroke()
                shape.lineWidth = 12
                shape.stroke()
            }
        }
    }

    private static func aspectFill(_ art: UIImage, in rect: CGRect) {
        guard art.size.width > 0, art.size.height > 0, let context = UIGraphicsGetCurrentContext() else { return }
        let scale = max(rect.width / art.size.width, rect.height / art.size.height)
        let size = CGSize(width: art.size.width * scale, height: art.size.height * scale)
        context.saveGState()
        context.clip(to: rect)
        art.draw(in: CGRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2, width: size.width, height: size.height))
        context.restoreGState()
    }

    private static func text(_ value: String, in rect: CGRect, font: String, size: CGFloat, color: UIColor, outline: Bool = false) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byWordWrapping
        var pointSize = size
        var attributes: [NSAttributedString.Key: Any] = [:]
        var bounds = CGRect.zero
        repeat {
            attributes = [.font: UIFont(name: font, size: pointSize) ?? .boldSystemFont(ofSize: pointSize),
                          .foregroundColor: color, .paragraphStyle: paragraph]
            bounds = (value as NSString).boundingRect(with: CGSize(width: rect.width, height: .greatestFiniteMagnitude),
                                                      options: .usesLineFragmentOrigin, attributes: attributes, context: nil)
            pointSize -= 3
        } while (bounds.height > rect.height || bounds.width > rect.width + 1) && pointSize > 14
        let target = CGRect(x: rect.minX, y: rect.midY - bounds.height / 2, width: rect.width, height: bounds.height)
        if outline {
            var stroke = attributes
            stroke[.strokeColor] = TableColors.ink
            stroke[.strokeWidth] = 16
            (value as NSString).draw(with: target, options: .usesLineFragmentOrigin, attributes: stroke, context: nil)
        }
        (value as NSString).draw(with: target, options: .usesLineFragmentOrigin, attributes: attributes, context: nil)
    }
}
