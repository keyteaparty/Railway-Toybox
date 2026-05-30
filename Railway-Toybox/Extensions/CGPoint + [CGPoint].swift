//
//  CGPoint.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/24.
//

import Foundation
import CoreGraphics

extension CGPoint {
    
    static func - (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
        CGPoint(x: lhs.x - rhs.x, y: lhs.y - rhs.y)
    }
    
    static func + (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
        CGPoint(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
    }
    
    static func * (lhs: CGPoint, rhs: CGFloat) -> CGPoint {
        CGPoint(x: lhs.x * rhs, y: lhs.y * rhs)
    }
    
    static func / (lhs: CGPoint, rhs: CGFloat) -> CGPoint {
        CGPoint(x: lhs.x / rhs, y: lhs.y / rhs)
    }
    
    func dot(_ other: CGPoint) -> CGFloat {
        x * other.x + y * other.y
    }
    
    func length() -> CGFloat {
        hypot(x, y)
    }
    
    func distance(to other: CGPoint) -> CGFloat {
        hypot(x - other.x, y - other.y)
    }
    
    func distanceSquared(to other: CGPoint) -> CGFloat {
        let dx = x - other.x
        let dy = y - other.y
        return dx * dx + dy * dy
    }
    
    func normalizedOrZero() -> CGPoint {
        let len = length()
        if len < 1e-6 { return .zero }
        return self * (1 / len)
    }
}

extension Array where Element == CGPoint {
    
    func distances(at indices: [Int]) -> [CGFloat] {
        guard count >= 2 else { return [] }
        return indices.compactMap { idx in
            let nextIndex = idx + 1
            guard idx >= 0, nextIndex < count else { return nil }
            let a = self[idx]
            let b = self[nextIndex]
            return hypot(a.x - b.x, a.y - b.y)
        }
    }

    func randomDistances(count sampleCount: Int) -> [CGFloat] {
        let count = Swift.min(sampleCount, self.count)
        var indices: [Int] = []
        for _ in 0..<count {
            let rand = self.indices.dropLast().randomElement()
            indices.append(rand!)
        }
        return distances(at: indices)
    }

    var distanceAverage: CGFloat? {
        let distances = distances(at: self.indices.dropLast())
        guard !distances.isEmpty else { return nil }
        let total = distances.reduce(0, +)
        return total / CGFloat(distances.count)
    }
}
