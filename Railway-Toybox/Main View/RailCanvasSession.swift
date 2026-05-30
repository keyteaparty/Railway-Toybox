//
//  RailStore.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/05.
//

import SwiftUI
import PencilKit
import Vision

@Observable
class RailCanvasSession {

    weak var canvas: RailDrawingPKView?
    weak var canvasImagePlacer: CanvasImagePlacer?
    weak var scrollView: CanvasScrollView?
    
    var strokes = [Stroke]()
    var images = [CanvasImage]()

    var geometrySize: CGSize = .zero
    var isCanvasAppeared: Bool = false
    
    var isARRailWorldViewVisible: Bool = false
    var isImagesControlPanelVisible: Bool = false
    
    var isSceneryVisible: Bool = false
    var isCanvasToolsDisabled: Bool = false
    
    var startSnap: SnapCandidate?
    var endSnap: SnapCandidate?
    
    var temporaryHint: UsageHint?

    init(canvas: RailDrawingPKView? = nil) {
        self.canvas = canvas
    }
    
    var isARViewAvailable: Bool {
        let loopStrokes = strokes.filter { $0.isLoop }
        if loopStrokes.isEmpty {
            let hasContourImages = images.filter { !$0.hidesAutoRail }
            return !hasContourImages.isEmpty
        } else {
            return true
        }
    }
    
    var isCanvasImageEditing: Bool {
        images.contains { $0.isEditing }
    }
    
    func resetCanvas() {
        canvas?.drawing.strokes.removeAll()
        strokes.removeAll()
        images.removeAll()
    }
    
    func scrollToCenter() {
        guard let scrollView else { return }
        let canvasSize = scrollView.canvasSize
        scrollView.contentOffset = CGPoint(
            x: (canvasSize.width - geometrySize.width) / 2,
            y: (canvasSize.height - geometrySize.height) / 2)
    }
    
    @discardableResult
    func updateStrokesFromPKDrawing(
        _ drawing: PKDrawing,
        isEraser: Bool = false
    ) -> StrokeFailureType? {
        
        //print(drawing.strokes.count, "->", strokes.count)
        
        if isEraser {
            strokes = drawing.strokes.compactMap { pk in
                let s = Stroke(pkStroke: pk)
                return s
            }
        } else {
            guard let last = drawing.strokes.last,
                  let new = Stroke(pkStroke: last) else { return nil }
            
            let isLarge = new.points.count > 30
            
            if isLarge {
                strokes.append(new)
            } else {
                return .smallStroke
            }
        }
        
        return nil
    }
    
    var undoStack: [Set<RailCanvasCommand>] = []
    var redoStack: [Set<RailCanvasCommand>] = []

    var canUndo: Bool {
        !undoStack.isEmpty
    }
}

enum RailCanvasCommand: Hashable {
    case addStroke(id: Int)
    case removeStroke(id: Int)
    case addImage(CanvasImage)
}

enum CanvasTool {
    
    case railPen
    //case pixelEraser
    case vectorEraser
    
    var pkTool: PKTool {
        switch self {
        case .railPen:
            PKInkingTool(
                ink: PKInk(.monoline, color: .railPen.withAlphaComponent(0.7)),
                width: 12.0)
        case .vectorEraser:
            PKEraserTool(.vector)
        }
    }
    
    var name: String {
        switch self {
        case .railPen:
            "Rail Pen"
        case .vectorEraser:
            "Eraser"
        }
    }
    
    var systemImage: String {
        switch self {
        case .railPen:
            "pencil.and.scribble"
        case .vectorEraser:
            "eraser"
        }
    }
}
