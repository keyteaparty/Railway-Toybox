//
//  GridCell.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/05.
//

import Foundation
import CoreGraphics
import PencilKit

struct Stroke: Equatable {
    
    var points: [CGPoint]
    var pkStroke: PKStroke
    var isLoop: Bool = false
    
    init?(pkStroke: PKStroke) {
        
        let ranges = pkStroke.maskedPathRanges
        if ranges.isEmpty {
            return nil
        }
        
        //print(ranges)
        
        guard let range = ranges.first, range.lowerBound < range.upperBound else {
            return nil
        }
        
        self.isLoop = pkStroke.isStrokeClosed
        self.pkStroke = pkStroke
        self.points = pkStroke.locations(in: ranges.merged())
    }
    
    init(points: [CGPoint]) {
        self.pkStroke = PKStroke(locations: points)
        self.points = pkStroke.locations()
    }
    
    var id: Int {
        pkStroke.id
    }

    var start: CGPoint? {
        points.first
    }
    
    var end: CGPoint? {
        points.last
    }
    
    var centerPoint: CGPoint {
        let xValues = points.map(\.x)
        let yValues = points.map(\.y)
        
        let minX = xValues.min() ?? 0
        let maxX = xValues.max() ?? 0
        let minY = yValues.min() ?? 0
        let maxY = yValues.max() ?? 0

        return CGPoint(x: (minX + maxX) * 0.5, y: (minY + maxY) * 0.5)
    }
    
    var bounds: CGRect {
        let xValues = points.map(\.x)
        let yValues = points.map(\.y)
        
        let minX = xValues.min() ?? 0
        let maxX = xValues.max() ?? 0
        let minY = yValues.min() ?? 0
        let maxY = yValues.max() ?? 0
        
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
    
    var boundsSize: CGSize {
        let xValues = points.map(\.x)
        let yValues = points.map(\.y)
        
        let minX = xValues.min() ?? 0
        let maxX = xValues.max() ?? 0
        let minY = yValues.min() ?? 0
        let maxY = yValues.max() ?? 0
        
        return CGSize(width: maxX - minX, height: maxY - minY)
    }
    
    func tailDirection() -> CGPoint? {
        guard points.count >= 2 else { return nil }
        let a = points[points.count - 2]
        let b = points[points.count - 1]
        let v = (b - a).normalizedOrZero()
        return (v == .zero) ? nil : v
    }
    
    func closedLoop() -> Stroke? {
        let count = points.count
        guard count >= 24 else { return nil }

        let k = 24
        var newPoints = points
        
        //newPoints[count - 1] = newPoints[0]
        
        let head = Array(newPoints.prefix(k))
        let tail = Array(newPoints.suffix(k))
        var windowPoints = tail + head
        
        let pks = PKStroke(locations: windowPoints)
        windowPoints = pks.locations()
        
        windowPoints = SavitzkyGolay.savitzkyGolaySmooth2(points: windowPoints, window: 11)
        
        newPoints = windowPoints + points[k...count - k]
        
        var stroke = Stroke(points: newPoints)
        stroke.isLoop = true
        return stroke
    }
    
    func merged(
        at myPoint: MergePoint,
        with other: Stroke,
        at otherPoint: MergePoint
    ) -> Stroke? {
        guard !self.points.isEmpty, !other.points.isEmpty else { return nil }

        var points0 = self.points
        var points1 = other.points

        if myPoint == .start {
            points0.reverse()
        }

        if otherPoint == .end {
            points1.reverse()
        }

        if let lastA = points0.last, let firstB = points1.first {
            let dx = lastA.x - firstB.x
            let dy = lastA.y - firstB.y
            let eps: CGFloat = 0.001
            if (dx * dx + dy * dy) <= (eps * eps) {
                points0.removeLast()
            }
        }

        let merged = points0 + points1
        let pks = PKStroke(locations: merged)

        let out = Stroke(pkStroke: pks)
        //out.isLoop = s0.isLoop || s1.isLoop
        return out
    }
    
    static func == (lhs: Stroke, rhs: Stroke) -> Bool {
        lhs.id == rhs.id
    }
    
    enum MergePoint {
        case start
        case end
    }
}

private extension Array where Element == ClosedRange<CGFloat> {
    func merged() -> ClosedRange<CGFloat>? {
        let lower = self.map(\.lowerBound).min()!
        let upper = self.map(\.upperBound).max()!
        
        return lower...upper
    }
}
