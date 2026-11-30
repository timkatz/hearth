import ImageIO
import UIKit

/// Museum photographs often include the painting's own frame, or a dark border round the
/// canvas. Hung inside our frame that reads as a second frame, so it is trimmed. The rule is
/// the web app's (web/src/standby/trim.ts): from each edge, drop lines that are nearly one
/// flat tone and clearly unlike the picture's middle, up to a cap.
enum BorderTrim {
    private static let sample = 160
    private static let maxTrim = 0.12
    private static let flat = 22.0
    private static let different = 34.0

    /// Whether this is a studio photograph: a painting on its easel beside a grey calibration
    /// card, which is a strip of neutral greys stepping steadily from dark to light. The rule
    /// is the web app's `hasGreyCard`. Such a photograph is left out rather than cropped.
    static func hasGreyCard(_ image: UIImage) -> Bool {
        guard let source = image.cgImage else { return false }
        let width = sample
        let height = max(1, Int(Double(source.height) * Double(sample) / Double(source.width)))
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
        func at(_ x: Int, _ y: Int) -> (tone: Double, grey: Bool) {
            let i = (y * width + x) * 4
            let r = Int(pixels[i]), g = Int(pixels[i + 1]), b = Int(pixels[i + 2])
            return (0.299 * Double(r) + 0.587 * Double(g) + 0.114 * Double(b), max(r, g, b) - min(r, g, b) < 18)
        }
        func ramp(_ length: Int, _ point: (Int) -> (tone: Double, grey: Bool)) -> Bool {
            for way in [1.0, -1.0] {
                var start = 0, low = 255.0, high = 0.0, last = 0.0
                for i in 0..<length {
                    let p = point(i)
                    if !p.grey || (i > start && (p.tone - last) * way < -6) {
                        start = i + (p.grey ? 0 : 1)
                        low = 255
                        high = 0
                    }
                    if p.grey {
                        low = min(low, p.tone)
                        high = max(high, p.tone)
                        last = p.tone
                        if Double(i - start + 1) >= Double(length) * 0.35 && high - low >= 100 { return true }
                    }
                }
            }
            return false
        }
        var rows = 0, columns = 0
        for y in 0..<height where Double(y) < Double(height) * 0.25 || Double(y) >= Double(height) * 0.75 {
            if ramp(width, { at($0, y) }) { rows += 1 }
        }
        for x in 0..<width where Double(x) < Double(width) * 0.25 || Double(x) >= Double(width) * 0.75 {
            if ramp(height, { at(x, $0) }) { columns += 1 }
        }
        return rows >= 3 || columns >= 3
    }

    /// A picture decoded no larger than a television needs, whatever size its file is.
    static func sized(_ data: Data, widest: Int = 2560) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let wanted: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: widest,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, wanted as CFDictionary).map { UIImage(cgImage: $0) }
    }

    static func trimmed(_ image: UIImage) -> UIImage {
        guard let source = image.cgImage else { return image }
        let width = sample
        let height = max(1, Int(Double(source.height) * Double(sample) / Double(source.width)))
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
        context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))

        func luma(_ x: Int, _ y: Int) -> Double {
            let i = (y * width + x) * 4
            return 0.299 * Double(pixels[i]) + 0.587 * Double(pixels[i + 1]) + 0.114 * Double(pixels[i + 2])
        }
        var inner = 0.0
        var count = 0.0
        for y in stride(from: Int(Double(height) * 0.3), to: Int(Double(height) * 0.7), by: 2) {
            for x in stride(from: Int(Double(width) * 0.3), to: Int(Double(width) * 0.7), by: 2) {
                inner += luma(x, y)
                count += 1
            }
        }
        inner /= max(1, count)

        func isBorder(_ values: [Double]) -> Bool {
            let mean = values.reduce(0, +) / Double(values.count)
            let spread = (values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)).squareRoot()
            return spread < flat && abs(mean - inner) > different
        }
        func column(_ x: Int) -> [Double] { (0..<height).map { luma(x, $0) } }
        func row(_ y: Int) -> [Double] { (0..<width).map { luma($0, y) } }
        func run(_ length: Int, _ line: (Int) -> [Double]) -> Int {
            var i = 0
            while Double(i) < Double(length) * maxTrim && isBorder(line(i)) { i += 1 }
            return i
        }
        let left = run(width) { column($0) }
        let right = run(width) { column(width - 1 - $0) }
        let top = run(height) { row($0) }
        let bottom = run(height) { row(height - 1 - $0) }
        guard left + right + top + bottom > 0 else { return image }

        func share(_ n: Int, _ length: Int) -> Double { n == 0 ? 0 : Double(n + 1) / Double(length) }
        let full = CGRect(x: 0, y: 0, width: source.width, height: source.height)
        let crop = CGRect(
            x: full.width * share(left, width),
            y: full.height * share(top, height),
            width: full.width * (1 - share(left, width) - share(right, width)),
            height: full.height * (1 - share(top, height) - share(bottom, height))
        ).integral
        guard let cut = source.cropping(to: crop) else { return image }
        return UIImage(cgImage: cut)
    }
}
