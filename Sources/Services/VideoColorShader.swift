import Foundation
import AVFoundation
import CoreImage
import UIKit

// MARK: - Video colour shader presets

/// A GPU colour-grade applied on top of video playback (Core Image filter chain rendered per frame).
struct VideoColorShader: Identifiable, Hashable {
    let id: String
    let name: String
    let subtitle: String
    /// Colour controls; 1.0 = unchanged.
    let saturation: Double
    /// CIVibrance amount; 0 = unchanged.
    let vibrance: Double
    /// 1.0 = unchanged.
    let contrast: Double
    /// 0.0 = unchanged.
    let brightness: Double
    /// -1 (cool) ... 1 (warm); 0 = unchanged.
    let warmth: Double
    /// Exposure in EV; 0 = unchanged.
    let exposure: Double
    /// Sharpening amount; 0 = unchanged.
    let sharpness: Double

    static let originalID = "original"
    static let defaultID = "vibrant"

    var isOriginal: Bool { id == Self.originalID }

    static let presets: [VideoColorShader] = [
        VideoColorShader(
            id: "original",
            name: "Original",
            subtitle: "No colour adjustment — the video plays exactly as encoded.",
            saturation: 1,
            vibrance: 0,
            contrast: 1,
            brightness: 0,
            warmth: 0,
            exposure: 0,
            sharpness: 0
        ),
        VideoColorShader(
            id: "vibrant",
            name: "Vibrant",
            subtitle: "Richer colour and a touch more depth for everyday watching.",
            saturation: 1.22,
            vibrance: 0.45,
            contrast: 1.08,
            brightness: 0.01,
            warmth: 0.05,
            exposure: 0.05,
            sharpness: 0.25
        ),
        VideoColorShader(
            id: "anime-pop",
            name: "Anime Pop",
            subtitle: "Bright, saturated colour that makes animation pop.",
            saturation: 1.35,
            vibrance: 0.55,
            contrast: 1.10,
            brightness: 0.03,
            warmth: 0.02,
            exposure: 0.10,
            sharpness: 0.45
        ),
        VideoColorShader(
            id: "cinema",
            name: "Cinema",
            subtitle: "Deeper contrast with a slightly warm, filmic tone.",
            saturation: 1.06,
            vibrance: 0.18,
            contrast: 1.18,
            brightness: -0.02,
            warmth: 0.10,
            exposure: 0,
            sharpness: 0.15
        ),
        VideoColorShader(
            id: "warm",
            name: "Warm Glow",
            subtitle: "Golden highlights and a cosy, warm white balance.",
            saturation: 1.12,
            vibrance: 0.28,
            contrast: 1.04,
            brightness: 0.02,
            warmth: 0.55,
            exposure: 0.06,
            sharpness: 0.10
        ),
        VideoColorShader(
            id: "cool",
            name: "Cool Night",
            subtitle: "Crisp, cooler tones for late-night viewing.",
            saturation: 1.10,
            vibrance: 0.25,
            contrast: 1.06,
            brightness: 0,
            warmth: -0.45,
            exposure: 0.02,
            sharpness: 0.20
        ),
        VideoColorShader(
            id: "soft",
            name: "Soft HDR",
            subtitle: "Lifted shadows with gentle, even colour.",
            saturation: 1.15,
            vibrance: 0.35,
            contrast: 0.98,
            brightness: 0.04,
            warmth: 0.04,
            exposure: 0.12,
            sharpness: 0
        )
    ]

    static func shader(withID id: String) -> VideoColorShader {
        presets.first { $0.id == id } ?? presets[0]
    }

    /// Applies the colour shader chain to a single frame with the given strength (0...1).
    func apply(to image: CIImage, strength: Double) -> CIImage {
        guard !isOriginal else { return image }
        let s = max(0, min(strength, 1))
        guard s > 0.001 else { return image }

        var output = image.clampedToExtent()

        let vibranceAmount = vibrance * s
        if abs(vibranceAmount) > 0.001 {
            output = output.applyingFilter("CIVibrance", parameters: ["inputAmount": vibranceAmount])
        }

        let effectiveSaturation = 1 + (saturation - 1) * s
        let effectiveContrast = 1 + (contrast - 1) * s
        let effectiveBrightness = brightness * s
        if abs(effectiveSaturation - 1) > 0.001 || abs(effectiveContrast - 1) > 0.001 || abs(effectiveBrightness) > 0.001 {
            output = output.applyingFilter(
                "CIColorControls",
                parameters: [
                    "inputSaturation": effectiveSaturation,
                    "inputContrast": effectiveContrast,
                    "inputBrightness": effectiveBrightness
                ]
            )
        }

        let warm = warmth * s
        if abs(warm) > 0.001 {
            output = output.applyingFilter(
                "CITemperatureAndTint",
                parameters: [
                    "inputNeutral": CIVector(x: 6500, y: 0),
                    "inputTargetNeutral": CIVector(x: 6500 - warm * 2400, y: 0)
                ]
            )
        }

        let ev = exposure * s
        if abs(ev) > 0.001 {
            output = output.applyingFilter("CIExposureAdjust", parameters: ["inputEV": ev])
        }

        let sharpen = sharpness * s
        if sharpen > 0.001 {
            output = output.applyingFilter("CISharpenLuminance", parameters: ["inputSharpness": sharpen])
        }

        return output.cropped(to: image.extent)
    }
}

// MARK: - Video composition & preview rendering

enum VideoShaderProcessor {
    private static let previewContext = CIContext()

    /// Builds a Core Image backed video composition that runs the colour shader on every frame.
    /// Returns nil for the Original preset or zero strength. HLS/progressive streams that reject custom
    /// compositions are handled by the player, which falls back to the unfiltered item.
    static func makeVideoComposition(shader: VideoColorShader, strength: Double, for asset: AVAsset) -> AVVideoComposition? {
        guard !shader.isOriginal, strength > 0.001 else { return nil }
        let clamped = max(0, min(strength, 1))
        return AVVideoComposition(asset: asset) { request in
            autoreleasepool {
                let output = shader.apply(to: request.sourceImage, strength: clamped)
                request.finish(with: output, context: nil)
            }
        }
    }

    private static let previewCache = NSCache<NSString, UIImage>()

    /// Renders (or returns a cached) sample scene with the colour shader applied, used for the Settings preview.
    static func previewImage(shader: VideoColorShader, strength: Double, size: CGSize = CGSize(width: 480, height: 225)) -> UIImage? {
        let clamped = max(0, min(strength, 1))
        let key = "\(shader.id)-\(Int((clamped * 100).rounded()))-\(Int(size.width))x\(Int(size.height))" as NSString
        if let cached = previewCache.object(forKey: key) {
            return cached
        }
        guard let image = renderPreviewImage(shader: shader, strength: clamped, size: size) else {
            return nil
        }
        previewCache.setObject(image, forKey: key)
        return image
    }

    private static func renderPreviewImage(shader: VideoColorShader, strength: Double, size: CGSize) -> UIImage? {
        let renderer = UIGraphicsImageRenderer(size: size)
        let base = renderer.image { context in
            let cg = context.cgContext
            let width = size.width
            let height = size.height

            // Sky gradient: indigo -> magenta -> amber
            let skyColors = [
                UIColor(red: 0.14, green: 0.09, blue: 0.40, alpha: 1).cgColor,
                UIColor(red: 0.80, green: 0.25, blue: 0.45, alpha: 1).cgColor,
                UIColor(red: 1.00, green: 0.62, blue: 0.26, alpha: 1).cgColor
            ] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: skyColors, locations: [0.0, 0.55, 1.0]) {
                cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: height), options: [])
            }

            // Sun
            cg.setFillColor(UIColor(red: 1.0, green: 0.88, blue: 0.55, alpha: 1).cgColor)
            cg.fillEllipse(in: CGRect(x: width * 0.68, y: height * 0.14, width: height * 0.34, height: height * 0.34))

            // Far hills
            let farHill = UIBezierPath()
            farHill.move(to: CGPoint(x: 0, y: height))
            farHill.addLine(to: CGPoint(x: 0, y: height * 0.58))
            farHill.addCurve(
                to: CGPoint(x: width * 0.45, y: height * 0.46),
                controlPoint1: CGPoint(x: width * 0.16, y: height * 0.42),
                controlPoint2: CGPoint(x: width * 0.30, y: height * 0.56)
            )
            farHill.addCurve(
                to: CGPoint(x: width, y: height * 0.62),
                controlPoint1: CGPoint(x: width * 0.66, y: height * 0.38),
                controlPoint2: CGPoint(x: width * 0.86, y: height * 0.52)
            )
            farHill.addLine(to: CGPoint(x: width, y: height))
            farHill.close()
            UIColor(red: 0.26, green: 0.10, blue: 0.38, alpha: 1).setFill()
            farHill.fill()

            // Near hills
            let nearHill = UIBezierPath()
            nearHill.move(to: CGPoint(x: 0, y: height))
            nearHill.addLine(to: CGPoint(x: 0, y: height * 0.76))
            nearHill.addCurve(
                to: CGPoint(x: width * 0.55, y: height * 0.68),
                controlPoint1: CGPoint(x: width * 0.22, y: height * 0.64),
                controlPoint2: CGPoint(x: width * 0.36, y: height * 0.78)
            )
            nearHill.addCurve(
                to: CGPoint(x: width, y: height * 0.80),
                controlPoint1: CGPoint(x: width * 0.74, y: height * 0.60),
                controlPoint2: CGPoint(x: width * 0.86, y: height * 0.72)
            )
            nearHill.addLine(to: CGPoint(x: width, y: height))
            nearHill.close()
            UIColor(red: 0.07, green: 0.05, blue: 0.14, alpha: 1).setFill()
            nearHill.fill()

            // Saturated accent bars (makes saturation / vibrance changes easy to see)
            let bars: [UIColor] = [
                UIColor(red: 0.10, green: 0.90, blue: 0.80, alpha: 1),
                UIColor(red: 0.95, green: 0.30, blue: 0.55, alpha: 1),
                UIColor(red: 0.55, green: 0.40, blue: 1.00, alpha: 1),
                UIColor(red: 0.95, green: 0.85, blue: 0.25, alpha: 1)
            ]
            for (index, color) in bars.enumerated() {
                color.setFill()
                let rect = CGRect(
                    x: width * 0.06 + CGFloat(index) * width * 0.062,
                    y: height * 0.10,
                    width: width * 0.042,
                    height: height * 0.16
                )
                UIBezierPath(roundedRect: rect, cornerRadius: 6).fill()
            }
        }

        guard let input = CIImage(image: base) else { return base }
        let output = shader.apply(to: input, strength: strength)
        guard let cgImage = previewContext.createCGImage(output, from: input.extent) else { return base }
        return UIImage(cgImage: cgImage)
    }
}
