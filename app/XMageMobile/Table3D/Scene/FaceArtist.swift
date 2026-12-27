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
            TableColors.parchment.setFill()
            UIBezierPath(roundedRect: CGRect(x: 28, y: 30, width: 334, height: 118), cornerRadius: 12).fill()
            UIBezierPath(roundedRect: CGRect(x: 28, y: 408, width: 334, height: 104), cornerRadius: 12).fill()
            text(name, in: CGRect(x: 38, y: 38, width: 314, height: 102), font: "Planewalker-Bold", size: 42, color: TableColors.ink)
            text(typeLine, in: CGRect(x: 38, y: 430, width: 314, height: 60), font: "Planewalker-Bold", size: 30, color: TableColors.ink)
        }
    }

    static func token(frame: UIImage?, art: UIImage?, name: String, colorKey: String) -> CGImage? {
        image(384, 320, opaque: true) { _, rect in
            let base = TableColors.color(colorKey)
            base.setFill()
            UIRectFill(rect)
            let window = rect.insetBy(dx: 26, dy: 26)
            if let art {
                aspectFill(art, in: window)
            } else {
                TableColors.night.setFill()
                UIRectFill(window)
                text(name, in: window.insetBy(dx: 10, dy: 18), font: "Planewalker-Bold", size: 50, color: TableColors.parchment)
            }
            if let frame {
                frame.draw(in: rect)
            } else {
                base.setStroke()
                let path = UIBezierPath(roundedRect: rect.insetBy(dx: 13, dy: 13), cornerRadius: 26)
                path.lineWidth = 26
                path.stroke()
            }
        }
    }

    static func coin(rim: UIImage?, art: UIImage?, name: String, colorKey: String) -> CGImage? {
        image(256, 256, opaque: true) { context, rect in
            TableColors.color(colorKey).setFill()
            UIRectFill(rect)
            context.saveGState()
            UIBezierPath(ovalIn: rect.insetBy(dx: 30, dy: 30)).addClip()
            if let art {
                aspectFill(art, in: rect.insetBy(dx: 30, dy: 30))
            } else {
                TableColors.night.setFill()
                UIRectFill(rect)
                text(name, in: rect.insetBy(dx: 44, dy: 80), font: "Planewalker-Bold", size: 36, color: TableColors.parchment)
            }
            context.restoreGState()
            if let rim {
                rim.draw(in: rect)
            } else {
                TableColors.brass.setStroke()
                let ring = UIBezierPath(ovalIn: rect.insetBy(dx: 26, dy: 26))
                ring.lineWidth = 10
                ring.stroke()
            }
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

    static func badge(plate: UIImage?, size: CGSize, text value: String, fill: UIColor) -> CGImage? {
        image(Int(size.width), Int(size.height)) { _, rect in
            if let plate {
                plate.draw(in: rect)
            } else {
                fill.setFill()
                TableColors.brass.setStroke()
                let path = UIBezierPath(roundedRect: rect.insetBy(dx: 4, dy: 4), cornerRadius: rect.height / 2 - 4)
                path.lineWidth = 6
                path.fill()
                path.stroke()
            }
            text(value, in: rect.insetBy(dx: 8, dy: 2), font: "Skranji-Bold", size: rect.height * 0.66, color: .white, outline: true)
        }
    }

    static func glyph(_ value: String, size: CGFloat, color: UIColor) -> CGImage? {
        image(128, 128) { _, rect in
            text(value, in: rect, font: "Skranji-Bold", size: size, color: color, outline: true)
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
