//
//  CanvasImage.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/11.
//

import SwiftUI
import Vision

@Observable
class CanvasImage: Identifiable, Hashable {
    let id: UUID
    
    let image: UIImage
    var frame: CGRect
    
    var subjectImage: UIImage?
    var subjectFrame: CGRect?
    var subjectContour: Stroke?
    var subjectAlpha: [UInt8]?
    
    var isEditing: Bool = false
    var hidesAutoRail: Bool = false
    
    init(image: UIImage, frame: CGRect) {
        self.id = UUID()
        self.image = image
        self.frame = frame
    }
    
    var mainFrame: CGRect {
        guard subjectImage != nil, let subjectFrame else {
            return frame
        }
        return hidesAutoRail ? frame : subjectFrame
    }
    
    private static func makeSubjectAlpha(from image: UIImage) -> [UInt8]? {
        guard let cgImage = image.cgImage else { return nil }
        
        let width = cgImage.width
        let height = cgImage.height
        
        let bytesPerPixel = 4
        let bytesPerRow = width * bytesPerPixel
        var rgba = [UInt8](repeating: 0, count: width * height * bytesPerPixel)
        
        guard let ctx = CGContext(
            data: &rgba,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        var a = [UInt8](repeating: 0, count: width * height)
        for i in 0..<(width * height) {
            a[i] = rgba[i * 4 + 3]
        }
        
        return a
    }
    
    @discardableResult
    func updateSubjectContour() async -> Bool {
        guard let (contours, subject) = try? await ImageContourDetector.perform(for: image) else {
            return false
        }
        let strokes = contours.map { contour in
            makeContourStroke(from: contour, frame: frame)
        }
        //let subjectFrame = frame
        
        subjectFrame = frame
        subjectImage = subject
        
        subjectContour = strokes.max {
            $0.points.count < $1.points.count
        }
        
        subjectAlpha = Self.makeSubjectAlpha(from: subject)
        
        return true
    }
    
    private func makeContourStroke(from vnContour: VNContour, frame: CGRect) -> Stroke {
        let normalized = vnContour.normalizedPoints
        let points = normalized.map { np in
            CGPoint(
                x: CGFloat(np.x) * frame.width + frame.minX,
                y: (1 - CGFloat(np.y)) * frame.height + frame.minY)
        }
        
        var stroke = Stroke(points: points)
        stroke.isLoop = true
        
        return stroke
    }

    static func == (lhs: CanvasImage, rhs: CanvasImage) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
