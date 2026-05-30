//
//  StrokeSnapper.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/16.
//

import UIKit

// MARK: - Models

enum SnapTarget: Equatable {
    case selfStart
    case otherStart(strokeID: Int)
    case otherEnd(strokeID: Int)
    
    var otherID: Int? {
        switch self {
        case .selfStart:
            nil
        case .otherStart(let strokeID):
            strokeID
        case .otherEnd(let strokeID):
            strokeID
        }
    }
}

struct SnapCandidate: Equatable {
    let target: SnapTarget
    let distance: CGFloat
    let snapPoint: CGPoint
}

// MARK: - Snap Logic

class StrokeSnapper {
    
    var snapRadiusOnScreen: CGFloat = 30

    func findCandidate(
        at point: CGPoint,
        currentStart: CGPoint,
        others: [Stroke],
        zoomScale: CGFloat,
        snapRadius: CGFont? = nil
    ) -> SnapCandidate? {
        
        let r = (snapRadiusOnScreen) / max(zoomScale, 0.0001)
        var candidate: SnapCandidate? = nil

        // 1) self roop
        let distSelf = point.distance(to: currentStart)
        if distSelf <= r {
            return SnapCandidate(target: .selfStart, distance: distSelf, snapPoint: currentStart)
        }

        // 2) others
        candidate = findCandidateFromOthers(at: point, others: others, r: r)
        
        return candidate
    }
    
    func findCandidateFromOthers(at point: CGPoint, others: [Stroke], r: CGFloat) -> SnapCandidate? {
        var candidate: SnapCandidate? = nil
        
        for stroke in others.filter({ !$0.isLoop }) {
            guard
                let otherStart = stroke.start,
                let otherEnd = stroke.end else { continue }

            let d0 = point.distance(to: otherStart)
            if d0 < r {
                let cand = SnapCandidate(
                    target: .otherStart(strokeID: stroke.id),
                    distance: d0,
                    snapPoint: otherStart)
                candidate = pickBetter(candidate, cand)
            }

            let d1 = point.distance(to: otherEnd)
            if d1 < r {
                let cand = SnapCandidate(
                    target: .otherEnd(strokeID: stroke.id),
                    distance: d1,
                    snapPoint: otherEnd)
                candidate = pickBetter(candidate, cand)
            }
        }
        return candidate
    }

    private func pickBetter(_ a: SnapCandidate?, _ b: SnapCandidate) -> SnapCandidate {
        guard let a else { return b }
        return (b.distance < a.distance) ? b : a
    }
}
