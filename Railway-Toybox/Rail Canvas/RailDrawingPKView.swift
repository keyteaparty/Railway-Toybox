//
//  HexGridCanvasView.swift
//  Railway Box
//
//  Created by Codex on 2026/02/06.
//

import SwiftUI
import PencilKit

class RailDrawingPKView: PKCanvasView {
    
    weak var session: RailCanvasSession?
    
    private var currentStrokeStart: CGPoint?
    private var currentStrokeEnd: CGPoint?
    private var currentStrokeLength: CGFloat?
    
    private let snapper = StrokeSnapper()
    private var canMakeLoop: Bool = false

    init() {
        super.init(frame: .zero)

        isMultipleTouchEnabled = false
        backgroundColor = .clear
        
        disableMenuInteractions()
        
        setupPKCanvas()
        
        self.snapper.snapRadiusOnScreen = 100
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func rebuildPKDrawing(from strokes: [Stroke]) {
        let pkStrokes = strokes.map(\.pkStroke)
        self.drawing = PKDrawing(strokes: pkStrokes)
        //print("👷rebuildPKDrawing")
        setNeedsDisplay()
    }
    
    private var isInkingToolSelected: Bool {
        tool is PKInkingTool
    }
    
    private var allStrokes: [Stroke] {
        session?.strokes ?? []
    }
    
    private var scrollViewZoomScale: CGFloat {
        session?.scrollView?.zoomScale ?? 1.0
    }
    
    private func setupPKCanvas() {
        self.drawingPolicy = .anyInput
        self.tool = CanvasTool.railPen.pkTool
    }
    
    private func disableMenuInteractions() {
        let views = [self] + self.subviewsRecursive
        for view in views {
            for interaction in view.interactions where interaction is UIEditMenuInteraction {
                view.removeInteraction(interaction)
            }
        }
    }
    
    //MARK: - Snap Preview
    
    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }

        context.saveGState()
        defer { context.restoreGState() }
        
        if let snap = session?.startSnap, let start = currentStrokeStart {
            drawSnapPreview(from: start, candidate: snap, in: context)
        }

        if let snap = session?.endSnap, let end = currentStrokeEnd {
            drawSnapPreview(from: end, candidate: snap, in: context)
        }
    }
    
    private func drawSnapPreview(from: CGPoint, candidate: SnapCandidate, in context: CGContext) {
        context.saveGState()

        let to = candidate.snapPoint

        // Preview line (dashed) to show connection
        context.setStrokeColor(UIColor.brown.withAlphaComponent(0.45).cgColor)
        context.setLineWidth(2.0)
        context.setLineCap(.round)

        context.setLineDash(phase: 0, lengths: [6, 6])

        context.beginPath()
        context.move(to: from)
        context.addLine(to: to)
        context.strokePath()

        context.restoreGState()
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        
        guard let touch = touches.first else { return }
        
        guard isInkingToolSelected else { return }
        
        let point = touch.location(in: self)
        currentStrokeStart = point
        currentStrokeEnd = point
        session?.endSnap = nil
        currentStrokeLength = 0
        
        session?.startSnap = snapper.findCandidateFromOthers(
            at: touch.location(in: self),
            others: allStrokes,
            r: snapper.snapRadiusOnScreen)
        
        //session?.hapticTrigger += 1
        
        super.touchesBegan(touches, with: event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let point = touch.location(in: self)
        
        super.touchesMoved(touches, with: event)
        
        guard isInkingToolSelected,
              let start = currentStrokeStart,
              let end = currentStrokeEnd,
              let length = currentStrokeLength
        else { return }
        
        let distToLast = point.distance(to: end)
        currentStrokeLength = length + distToLast
        currentStrokeEnd = point
        
        let isLong = length > 250.0
        
        if !canMakeLoop && isLong {
            canMakeLoop = true
        }
        
        if canMakeLoop {
            session?.endSnap = snapper.findCandidate(
                at: point,
                currentStart: start,
                others: allStrokes,
                zoomScale: scrollViewZoomScale
            )
        } else {
            session?.endSnap = snapper.findCandidateFromOthers(
                at: point,
                others: allStrokes,
                r: snapper.snapRadiusOnScreen)
        }
        
        if session?.endSnap != nil {
            currentStrokeEnd = point
        }
        
        setNeedsDisplay()
    }
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        
        guard let touch = touches.first else { return }
        
        currentStrokeEnd = touch.location(in: self)
        canMakeLoop = false
        currentStrokeLength = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        currentStrokeStart = nil
        currentStrokeEnd = nil
        session?.startSnap = nil
        session?.endSnap = nil
        canMakeLoop = false
        currentStrokeLength = nil
        super.touchesCancelled(touches, with: event)
    }
}

private extension UIView {
    var subviewsRecursive: [UIView] {
        return subviews + subviews.flatMap { $0.subviewsRecursive }
    }
}
