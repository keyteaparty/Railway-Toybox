//
//  SnapAndContourOverlayView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/26.
//

import UIKit

class SnapPointOverlayView: UIView {
    
    private var snapPoints: [CGPoint] = []
    
    private let size = 24.0
    private let pointColor: UIColor = .black.withAlphaComponent(0.5)
    
    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = .clear
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func updatePoints(to points: [CGPoint]) {
        self.snapPoints = points
        setNeedsDisplay()
    }
    
    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }

        context.saveGState()
        defer { context.restoreGState() }

        for point in snapPoints {
            drawSnapPoint(at: point, in: context)
        }
    }
    
    private func drawSnapPoint(at point: CGPoint, in context: CGContext) {
        context.saveGState()
        defer { context.restoreGState() }
        
        context.setFillColor(pointColor.cgColor)
        let pStart = CGRect(
            x: point.x - size / 2,
            y: point.y - size / 2,
            width: size,
            height: size
        )
        context.fillEllipse(in: pStart)
    }
}

