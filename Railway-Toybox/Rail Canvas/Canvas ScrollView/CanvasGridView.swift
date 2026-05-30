//
//  CanvasGridView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/25.
//

import UIKit

class CanvasGridView: UIView {
    
    private let gridSize: CGFloat = 30
    private let lineWidth: CGFloat = 1
    private let lineColor = UIColor.gray.withAlphaComponent(0.3)

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.setStrokeColor(lineColor.cgColor)
        context.setLineWidth(lineWidth)

        let cols = Int(ceil(rect.width / gridSize))
        let rows = Int(ceil(rect.height / gridSize))

        for col in 0...cols {
            let x = CGFloat(col) * gridSize
            context.move(to: CGPoint(x: x, y: 0))
            context.addLine(to: CGPoint(x: x, y: rect.height))
        }

        for row in 0...rows {
            let y = CGFloat(row) * gridSize
            context.move(to: CGPoint(x: 0, y: y))
            context.addLine(to: CGPoint(x: rect.width, y: y))
        }

        context.strokePath()
    }
}
