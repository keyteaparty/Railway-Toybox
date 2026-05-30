//
//  CanvasScrollView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/12.
//

import UIKit
import Foundation
import PencilKit

class CanvasScrollView: UIScrollView, UIScrollViewDelegate {

    weak var canvasSession: RailCanvasSession?
    
    var tapGesture = UITapGestureRecognizer()

    private let contentView = UIView()
    private let groundImageView = UIImageView()
    private let gridView = CanvasGridView()
    private let sceneryStickersView = UIView()
    private let snapPointsView = SnapPointOverlayView()

    private let imagesContainer = UIView()
    private var imageViews = [UUID : CanvasImageView]()
    //private let railStrokesView = RailStrokesView()

    let canvasSize = CGSize(width: 3000, height: 3000)

    init(canvas: RailDrawingPKView, frame: CGRect) {
        
        self.tapGesture = UITapGestureRecognizer()
        
        super.init(frame: frame)
        setupScrollView()
        setupGroundImageView()
        
        contentView.addSubview(groundImageView)
        contentView.addSubview(gridView)
        contentView.addSubview(sceneryStickersView)
        contentView.addSubview(imagesContainer)
        contentView.addSubview(canvas)
        contentView.addSubview(snapPointsView)
        //contentView.addSubview(railStrokesView)

        addSubview(contentView)
        
        gridView.backgroundColor = .clear
        gridView.frame = contentFrame
        
        canvas.frame = contentFrame
        
        imagesContainer.frame = contentFrame
        sceneryStickersView.frame = contentFrame
        snapPointsView.frame = contentFrame
        
        tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        tapGesture.isEnabled = false
        addGestureRecognizer(tapGesture)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented.")
    }
    
    @objc private func handleTap(_ g: UITapGestureRecognizer) {
        let locationInSelf = g.location(in: self)
        let locationInContent = convert(locationInSelf, to: contentView)
        
//        print(locationInSelf)
//        print(locationInContent)
        
        if let placer = canvasSession?.canvasImagePlacer, placer.isPlacingImage {
            canvasSession?.canvas?.isDrawingEnabled = true
            placer.placePendingImage(at: locationInContent)
            tapGesture.isEnabled = false
            isScrollEnabled = true
            
            return
        }
    }
    
    private func setupGroundImageView() {
        let image = GrassTileGenerator.makeTile(size: 3000, triangleCount: 3000)
        groundImageView.image = image
        groundImageView.frame = contentFrame
        groundImageView.alpha = 0.9
    }

    private func setupScrollView() {
        self.delegate = self
        self.bouncesZoom = true
        self.alwaysBounceVertical = true
        self.alwaysBounceHorizontal = true
        self.panGestureRecognizer.minimumNumberOfTouches = 1
        self.contentInsetAdjustmentBehavior = .never
        self.delaysContentTouches = false
        self.maximumZoomScale = 6.0
        
        addSubview(contentView)
        contentView.frame = contentFrame
        contentView.backgroundColor = .white
    }
    
    func setMinZoomScaleLimit(to scale: CGFloat) {
        self.minimumZoomScale = scale
    }

    var visibleFrame: CGRect {
        let scale = zoomScale
        let origin = CGPoint(
            x: (contentOffset.x + adjustedContentInset.left) / scale,
            y: (contentOffset.y + adjustedContentInset.top) / scale
        )
        let size = CGSize(
            width: bounds.width / scale,
            height: bounds.height / scale
        )
        return CGRect(origin: origin, size: size)
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        contentView
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        let scale = scrollView.zoomScale
        imageViews.values.forEach { view in
            view.updateZoomScale(scale)
        }
    }
    
    private var contentFrame: CGRect {
        CGRect(origin: .zero, size: canvasSize)
    }
    
    // MARK: - Snap Points
    
    func updateSnapPoints(for strokes: [Stroke]) {
        let filtered = strokes.filter { !$0.isLoop }
        let starts = filtered.compactMap(\.start)
        let ends = filtered.compactMap(\.end)
        
        snapPointsView.updatePoints(to: starts + ends)
    }
    
    // MARK: - Scenery
    
    private func stickerSize(for emoji: String) -> CGFloat {
        switch emoji {
        case "🌳":
            72
        case "🪨", "🪵":
            44
        default:
            44
        }
    }
    
    func updateSceneryStickers() {
        
        let bounds = WorldBounds(cgSize: canvasSize, worldScale: 1.0)
        
        guard let scenery = SceneryBuilder.makeScenery(bounds: bounds, railPolylines: []) else {
            return
        }
        
        sceneryStickersView.subviews.forEach {
            $0.removeFromSuperview()
        }
        
        let (trees, stones, logs) = scenery.canvasCoordinates(size: canvasSize)
        
        for point in trees {
            addScenerySticker(emoji: "🌳", at: point)
        }
        for point in stones {
            addScenerySticker(emoji: "🪨", at: point)
        }
        for point in logs {
            addScenerySticker(emoji: "🪵", at: point)
        }
    }

    func setSceneryVisible(_ isVisible: Bool) {
        sceneryStickersView.isHidden = !isVisible
    }
    
    func addScenerySticker(emoji: String, at point: CGPoint) {
        let size = stickerSize(for: emoji)
        let sticker = EmojiStickerView(emoji: emoji, fontSize: size)
        sticker.center = point
        sceneryStickersView.addSubview(sticker)
    }
    
    // MARK: - Canvas Image
    
    func addCanvasImage(_ image: CanvasImage) {
        let view = CanvasImageView(canvasImage: image)
        view.frame = image.frame
        view.updateZoomScale(zoomScale)

        imagesContainer.addSubview(view)
        imageViews[image.id] = view
    }

    func updateCanvasImages(to images: [CanvasImage]) {
        
        let newIDs = Set(images.map(\.id))
        let existingIDs = Set(imageViews.keys)

        let idsToAdd = newIDs.subtracting(existingIDs)
        for image in images where idsToAdd.contains(image.id) {
            addCanvasImage(image)
        }

        syncImageEditingState()

        for image in images {
            imageViews[image.id]?.updateContent()
            imageViews[image.id]?.updateZoomScale(zoomScale)
        }

        let idsToRemove = existingIDs.subtracting(newIDs)
        for id in idsToRemove {
            imageViews[id]?.removeFromSuperview()
            imageViews[id] = nil
        }
    }

    func removeCanvasImage(_ image: CanvasImage) {
        imageViews[image.id]?.removeFromSuperview()
    }
    
    func zoomForCanvasImage(_ image: CanvasImage) {

        let frame = image.mainFrame
        let margin = 0.15
        
        let x = Int(frame.minX - frame.width * margin * 2)
        let y = Int(frame.minY - frame.height * margin * 2)
        let width = Int(frame.width * (1 + margin * 4))
        let height = Int(frame.height * (1 + margin * 4))
        
        let zoomRect = CGRect(x: x, y: y, width: width, height: height)
        
        zoom(to: zoomRect, animated: true)
    }

    private func syncImageEditingState() {
        guard let session = canvasSession else { return }
        let isEditingEnabled = session.images.contains {
            $0.isEditing
        }
        imageViews.values.forEach { view in
            view.isEditingEnabled = view.canvasImage.isEditing
        }
        session.canvas?.isUserInteractionEnabled = !isEditingEnabled
        session.canvas?.isDrawingEnabled = !isEditingEnabled
    }
}
