//
//  PKStrokes.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/24.
//

import PencilKit
import Foundation

extension PKStroke {
    
    init(locations: [CGPoint]) {
        let pk = CanvasTool.railPen.pkTool as! PKInkingTool
        let size = pk.width + 2
        let points = locations.enumerated().map { i, l in
            PKStrokePoint(
                location: l,
                timeOffset: TimeInterval(i) / 10,
                size: CGSize(width: size, height: size),
                opacity: 1,
                force: 1,
                azimuth: 0,
                altitude: .pi / 2)
        }
        let path = PKStrokePath(controlPoints: points, creationDate: .now)
        self.init(ink: pk.ink, path: path)
    }
    
    func locations(in range: ClosedRange<CGFloat>? = nil) -> [CGPoint] {
        let distance = 3.5
        return path
            .interpolatedPoints(in: range, by: .distance(distance))
            .map(\.location)
    }
    
    var isStrokeClosed: Bool {
        guard let lower = path.first, let upper = path.last else { return false }
        
        var sum = 0.0
        let sampleCount = min(10, path.count - 2)
        for i in 0..<sampleCount {
            let p0 = path[i]
            let p1 = path[i + 1]
            let dist = p0.location.distance(to: p1.location)
            sum += dist
        }
        let average = sum / Double(sampleCount)
        let distance = lower.location.distance(to: upper.location)
        
        return distance < average * 1.5
    }
    
    var id: Int {
        func quant(_ v: CGFloat) -> CGFloat {
            (v * 10).rounded() / 10
        }
        
        var hasher = Hasher()
        hasher.combine(path.creationDate.timeIntervalSinceReferenceDate)
        hasher.combine(quant(renderBounds.origin.x))
        hasher.combine(quant(renderBounds.origin.y))
        hasher.combine(quant(path.last!.timeOffset))
        hasher.combine(maskedPathRanges)
        hasher.combine(mask)
        hasher.combine(maskedPathRanges.count)
        hasher.combine(path.count)

        return hasher.finalize()
    }
}
