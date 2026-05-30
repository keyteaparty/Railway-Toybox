//
//  RailCanvasView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/08.
//

import SwiftUI
import PencilKit

struct RailDrawingContainerView: UIViewRepresentable {
    
    @Environment(RailCanvasSession.self) private var session
    
    //@State private var isInitial: Bool = true
    
    private let canvas = RailDrawingPKView()
    
    func makeUIView(context: Context) -> CanvasScrollView {
        let scrollView = CanvasScrollView(canvas: canvas, frame: .zero)
        scrollView.canvasSession = session
        scrollView.setSceneryVisible(session.isSceneryVisible)
        
        canvas.session = session
        canvas.delegate = context.coordinator
        canvas.drawingPolicy = .pencilOnly
        
        session.canvas = canvas
        session.scrollView = scrollView
        
        return scrollView
    }
    
    func updateUIView(_ uiView: CanvasScrollView, context: Context) {
        
        uiView.updateCanvasImages(to: session.images)
        uiView.updateSnapPoints(for: session.strokes)
        uiView.setSceneryVisible(session.isSceneryVisible)
        
        let geometrySize = session.geometrySize
        let min = max(geometrySize.width, geometrySize.height)
        let minScle = min / uiView.canvasSize.width
        uiView.setMinZoomScaleLimit(to: minScle)
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(session: session)
    }
    
    class Coordinator: NSObject, PKCanvasViewDelegate {
        
        let session: RailCanvasSession
        
        private var isSVCentered: Bool = false
        
        private var canUpdateSessionStrokes: Bool = true
        
        init(session: RailCanvasSession) {
            self.session = session
        }
        
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            guard canUpdateSessionStrokes else {
                return
            }
            
            canvasView.isDrawingEnabled = false
            canUpdateSessionStrokes = false
            
            defer {
                canvasView.isDrawingEnabled = true
                session.startSnap = nil
                session.endSnap = nil
                canUpdateSessionStrokes = true
                session.scrollView?.setNeedsDisplay()
            }
            
            let isEraser = canvasView.tool is PKEraserTool
            
            let failure1 = session.updateStrokesFromPKDrawing(canvasView.drawing, isEraser: isEraser)
            
            if isEraser { return }
            
            if let failure1 {
                displayFailureHint(for: failure1)
                canvasView.undoManager?.undo()
                return
            }
            
            let (success, failure2) = applySnapAndMerge()
            
            guard !success else { return }
            
            session.strokes.removeLast()
            canvasView.undoManager?.undo()
            
            guard let failure2 else { return }
            displayFailureHint(for: failure2)
        }
        
        private var displayHintTask: Task<Void, Never>?
        
        private func displayFailureHint(for failure: StrokeFailureType) {
            session.temporaryHint = failure.hint
            
            displayHintTask?.cancel()
            displayHintTask = nil
            
            displayHintTask = Task {
                do {
                    try await Task.sleep(for: .seconds(2))
                } catch {
                    return
                }
                await MainActor.run {
                    session.temporaryHint = nil
                }
            }
        }
        
        private var allStrokes: [Stroke] {
            session.strokes
        }
        
        @discardableResult
        private func applySnapAndMerge() -> (Bool, StrokeFailureType?) {
            
            let startSnap = session.startSnap
            let endSnap = session.endSnap
            
            if startSnap == nil && endSnap == nil {
                return (true, nil)
            }
            
            guard let currentStroke = allStrokes.last else { return (true, nil) }
            
            // self loop
            if let endSnap, endSnap.target == .selfStart, let closed = currentStroke.closedLoop() {
                let failure = checkAvailableLoop(for: closed)
                
                if failure == nil {
                    session.strokes.removeLast()
                    session.strokes.append(closed)
                    session.canvas?.rebuildPKDrawing(from: session.strokes)
                }
                return (failure == nil, failure)
            }
            
            var newStroke: Stroke = currentStroke
            
            if let startSnap {
                let merged = applyMergeWithOther(for: newStroke, at: .start, with: startSnap)
                newStroke = merged ?? newStroke
            }
            
            let startOther = startSnap?.target.otherID
            let endOther = endSnap?.target.otherID
            
            // same otherID
            if startOther == endOther {
                guard let closed = newStroke.closedLoop() else {
                    return (false, nil)
                }
                newStroke = closed
            }
            // different otherID
            else if let endSnap, startSnap != nil {
                let merged = applyMergeWithOther(for: newStroke, at: .start, with: endSnap)
                newStroke = merged ?? newStroke
            }
            // endSnap only
            else if let endSnap {
                let merged = applyMergeWithOther(for: newStroke, at: .end, with: endSnap)
                newStroke = merged ?? newStroke
            }
            
            let failure = checkAvailableLoop(for: newStroke)
            
            if failure != nil {
                //print("Stroke is not Valid:", failure)
            } else {
                session.strokes.removeAll {
                    $0.id == startOther || $0.id == endOther
                }
                session.strokes.removeLast()
                session.strokes.append(newStroke)
                session.canvas?.rebuildPKDrawing(from: session.strokes)
            }
            
            return (failure == nil, failure)
        }
        
        private func applyMergeWithOther(
            for stroke: Stroke,
            at point: Stroke.MergePoint,
            with snap: SnapCandidate
        ) -> Stroke? {
            let otherPoint: Stroke.MergePoint = switch snap.target {
            case .selfStart, .otherStart:
                    .start
            case .otherEnd:
                    .end
            }
            
            guard
                let id = snap.target.otherID,
                let index = allStrokes.firstIndex(where: { $0.id == id }),
                let merged = stroke.merged(at: point, with: allStrokes[index], at: otherPoint)
            else {
                return nil
            }
            
            return merged
        }
        
        private func checkAvailableLoop(for stroke: Stroke) -> StrokeFailureType? {
            guard stroke.isLoop else { return nil }
            
            let count = stroke.points.count
            let size = stroke.boundsSize
            let area = size.width * size.height
            let density = CGFloat(count) / area
            
            if count < 250 {
                return .smallStroke
            }
            
            if density > 0.006 {
                return .hightDensity
            }
            return nil
        }
    }
}

enum StrokeFailureType {
    
    case smallStroke
    case hightDensity
    
    var hint: UsageHint? {
        switch self {
        case .smallStroke:
                .smallStroke
        case .hightDensity:
                .highDensityStroke
        }
    }
}

#Preview {
    Text("")
}
