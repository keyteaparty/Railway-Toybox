//
//  CanvasImagePlacer.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/24.
//

import SwiftUI
import PencilKit
import Vision

@Observable
class CanvasImagePlacer {
    
    let canvasSession: RailCanvasSession
    
    init(canvasSession: RailCanvasSession) {
        self.canvasSession = canvasSession
    }
    
    private var pendingImage: UIImage?
    
    private let minImageArea = 400000.0
    
    var isPlacingImage: Bool {
        pendingImage != nil
    }
    
    private var images: [CanvasImage] {
        canvasSession.images
    }
    
    private var scrollView: CanvasScrollView? {
        canvasSession.scrollView
    }
    
    func cancelPlacing() {
        pendingImage = nil
        scrollView?.tapGesture.isEnabled = false
        scrollView?.isScrollEnabled = true
    }
    
    func placeImage(_ image: UIImage) {
        guard let scrollView, var frame = centerFrame(for: image) else { return }
        
        frame = frame.expanded(toMinimumArea: minImageArea)
        
        if shouldZoomOut(target: frame) {
            let scale = scrollView.minimumZoomScale
            pendingImage = image
            canvasSession.canvas?.isDrawingEnabled = false
            
            scrollView.setZoomScale(scale, animated: true)
            scrollView.isScrollEnabled = false
            scrollView.tapGesture.isEnabled = true
            return
        }
        
        Task {
            let canvasImage = await makeCanvasImage(image: image, frame: frame)
            await MainActor.run {
                canvasSession.images.append(canvasImage)
                scrollView.zoomForCanvasImage(canvasImage)
            }
        }
    }
    
    private func shouldZoomOut(target: CGRect? = nil) -> Bool {
        guard let visibleFrame = scrollView?.visibleFrame else {
            return false
        }
        let target = target ?? visibleFrame.centerScaled(by: 0.7)
        
        var sum: CGFloat = 0
        for rect in images.map(\.frame) {
            let i = rect.intersection(target)
            if !i.isNull {
                sum += i.width * i.height
            }
        }
        for stroke in canvasSession.strokes {
            let i = stroke.bounds.intersection(target)
            if !i.isNull {
                sum += i.width * i.height
            }
        }
        return sum != 0
    }

    func placePendingImage(at location: CGPoint) {
        defer {
            pendingImage = nil
        }
        
        guard let pendingImage, let scrollView else {
            return
        }
        
        let geometryRect = CGRect(origin: .zero, size: canvasSession.geometrySize)
        let aspectFitFrame = CGRect.aspectFitFrame(for: pendingImage, in: geometryRect)
        let size = imageSizeForPendingImage ?? aspectFitFrame.size
        
        let origin = CGPoint(x: location.x - size.width / 2, y: location.y - size.height / 2)
        let frame = CGRect(origin: origin, size: size)
        let expanded = frame.expanded(toMinimumArea: minImageArea)
        let canvasRect = CGRect(origin: .zero, size: scrollView.canvasSize)
        let clamped = expanded.clamped(to: canvasRect)

        Task {
            let canvasImage = await makeCanvasImage(image: pendingImage, frame: clamped)
            await MainActor.run {
                canvasSession.images.append(canvasImage)
                scrollView.zoomForCanvasImage(canvasImage)
            }
        }
    }
    
    private var imageSizeForPendingImage: CGSize? {
        guard !images.isEmpty else { return nil }

        let rects = images.map(\.frame)
        let totalArea = rects.reduce(CGFloat(0)) {
            $0 + ($1.width * $1.height)
        }
        let aveArea = totalArea / CGFloat(rects.count)
        
        guard let size = pendingImage?.size else {
            return nil
        }
        
        let aspectRatio = size.width / size.height
        let width = sqrt(aveArea * aspectRatio)
        let height = width / aspectRatio

        return CGSize(width: width, height: height)
    }
    
    private func centerFrame(for image: UIImage) -> CGRect? {
        guard let scrollView else { return nil }
        
        let visibleFrame = scrollView.visibleFrame
        let centerFrame = visibleFrame.centerScaled(by: 0.7)
        return CGRect.aspectFitFrame(for: image, in: centerFrame)
    }
    
    private func makeCanvasImage(image: UIImage, frame: CGRect) async -> CanvasImage {
        let canvasImage = CanvasImage(image: image, frame: frame)
        await canvasImage.updateSubjectContour()
        return canvasImage
    }
}
