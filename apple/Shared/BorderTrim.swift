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
