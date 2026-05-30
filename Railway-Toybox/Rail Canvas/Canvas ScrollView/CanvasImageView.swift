//
//  CanvasImageView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/26.
//

import UIKit

class CanvasImageView: UIImageView {
    
    let canvasImage: CanvasImage
    
    enum Corner {
        case topLeft
        case topRight
        case bottomLeft
        case bottomRight
    }
    
    enum DragMode {
        case move
        case resize(Corner)
    }
    
    private let minSize = CGSize(width: 500, height: 500)
    private let baseCornerHitSize: CGFloat = 100
    private let baseCornerHandleSize: CGFloat = 30
    private var zoomScale: CGFloat = 1
    
    var isEditingEnabled: Bool = false {
        didSet {
            isUserInteractionEnabled = isEditingEnabled
            setCornerHandlesVisible(isEditingEnabled)
            updateContourLayer()
        }
    }
    
    private var dragMode: DragMode?
    private var initialFrame: CGRect = .zero
    private var initialCenter: CGPoint = .zero
    private var initialCanvasImage: CanvasImage?
    
    private let topLeftHandle = UIView()
    private let topRightHandle = UIView()
    private let bottomLeftHandle = UIView()
    private let bottomRightHandle = UIView()
    private let contourLayer = CAShapeLayer()
    
    init(canvasImage: CanvasImage) {
        self.canvasImage = canvasImage
        super.init(image: Self.displayImage(for: canvasImage))
        setupView()
        updateContent()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupView() {
        isUserInteractionEnabled = isEditingEnabled
        contentMode = .scaleAspectFit
        setupCornerHandles()
        setupContourLayer()
        
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        addGestureRecognizer(pan)
    }

    private static func displayImage(for image: CanvasImage) -> UIImage {
        if image.hidesAutoRail {
            return image.image
        }
        return image.subjectImage ?? image.image
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        layoutCornerHandles()
        updateContourLayer()
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        if isEditingEnabled {
            let hitSize = adjustedCornerHitSize
            let expanded = bounds.insetBy(dx: -hitSize, dy: -hitSize)
            if expanded.contains(point) {
                return true
            }
        }
        return super.point(inside: point, with: event)
    }

    func updateContent() {
        image = Self.displayImage(for: canvasImage)
        updateContourLayer()
    }

    func updateZoomScale(_ scale: CGFloat) {
        zoomScale = max(scale, 0.01)
        layoutCornerHandles()
        setNeedsLayout()
    }
    
    // MARK: - Corner Handles
    
    private func setupCornerHandles() {
        let handles = [topLeftHandle, topRightHandle, bottomLeftHandle, bottomRightHandle]
        for handle in handles {
            handle.backgroundColor = .white
            handle.layer.cornerRadius = baseCornerHandleSize / 2
            handle.layer.borderWidth = 1
            handle.layer.borderColor = UIColor.black.withAlphaComponent(0.35).cgColor
            handle.isUserInteractionEnabled = false
            handle.isHidden = !isEditingEnabled
            addSubview(handle)
        }
    }
    
    private func setCornerHandlesVisible(_ isVisible: Bool) {
        topLeftHandle.isHidden = !isVisible
        topRightHandle.isHidden = !isVisible
        bottomLeftHandle.isHidden = !isVisible
        bottomRightHandle.isHidden = !isVisible
    }
    
    private func layoutCornerHandles() {
        let sizeValue = adjustedCornerHandleSize
        let size = CGSize(width: sizeValue, height: sizeValue)
        let radius = sizeValue / 2
        let offset = -sizeValue / 2
        topLeftHandle.frame = CGRect(origin: CGPoint(x: offset, y: offset), size: size)
        topLeftHandle.layer.cornerRadius = radius
        topRightHandle.frame = CGRect(origin: CGPoint(x: bounds.width + offset, y: offset), size: size)
        topRightHandle.layer.cornerRadius = radius
        bottomLeftHandle.frame = CGRect(origin: CGPoint(x: offset, y: bounds.height + offset), size: size)
        bottomLeftHandle.layer.cornerRadius = radius
        bottomRightHandle.frame = CGRect(origin: CGPoint(x: bounds.width + offset, y: bounds.height + offset), size: size)
        bottomRightHandle.layer.cornerRadius = radius
    }

    private var adjustedCornerHandleSize: CGFloat {
        let scaled = baseCornerHandleSize / zoomScale
        return min(max(scaled, 6), 40)
    }

    private var adjustedCornerHitSize: CGFloat {
        let scaled = baseCornerHitSize / zoomScale
        return min(max(scaled, 20), 140)
    }
    
    private func corner(for point: CGPoint) -> Corner? {
        let hitSize = adjustedCornerHitSize
        let half = hitSize / 2

        let topLeft = CGRect(x: -half, y: -half, width: hitSize, height: hitSize)
        let topRight = CGRect(x: bounds.width - half, y: -half, width: hitSize, height: hitSize)
        let bottomLeft = CGRect(x: -half, y: bounds.height - half, width: hitSize, height: hitSize)
        let bottomRight = CGRect(x: bounds.width - half, y: bounds.height - half, width: hitSize, height: hitSize)
        
        if topLeft.contains(point) { return .topLeft }
        if topRight.contains(point) { return .topRight }
        if bottomLeft.contains(point) { return .bottomLeft }
        if bottomRight.contains(point) { return .bottomRight }
        return nil
    }
    
    // MARK: - Resize, Change scale
    
    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard isEditingEnabled else { return }
        switch gesture.state {
        case .began:
            initialFrame = frame
            initialCenter = center
            initialCanvasImage = canvasImage
            
            let location = gesture.location(in: self)
            if let corner = corner(for: location) {
                dragMode = .resize(corner)
            } else {
                dragMode = .move
            }
        case .changed:
            guard let dragMode else { return }
            let translation = gesture.translation(in: superview)
            
            switch dragMode {
            case .move:
                center = CGPoint(
                    x: initialCenter.x + translation.x,
                    y: initialCenter.y + translation.y
                )
                canvasImage.frame = frame
            case .resize(let corner):
                let newFrame = resizedFrame(from: initialFrame, translation: translation, corner: corner)
                frame = newFrame
                canvasImage.frame = newFrame
            }
        case .ended, .cancelled, .failed:
            dragMode = nil
            initialCanvasImage = nil
            
            Task {
                await canvasImage.updateSubjectContour()
                await MainActor.run {
                    updateContent()
                }
            }
        default:
            break
        }
    }
    
    private func resizedFrame(from frame: CGRect, translation: CGPoint, corner: Corner) -> CGRect {
        
        let aspect = frame.height > 0 ? (frame.width / frame.height) : 1
        let signX: CGFloat = (corner == .topLeft || corner == .bottomLeft) ? -1 : 1
        let signY: CGFloat = (corner == .topLeft || corner == .topRight) ? -1 : 1
        
        let targetWidth = frame.width + translation.x * signX
        let targetHeight = frame.height + translation.y * signY
        
        var width = max(minSize.width, targetWidth)
        var height = max(minSize.height, targetHeight)
        
        if width / max(height, 0.001) > aspect {
            width = height * aspect
        } else {
            height = width / aspect
        }
        
        switch corner {
        case .topLeft:
            return CGRect(
                x: frame.maxX - width,
                y: frame.maxY - height,
                width: width,
                height: height
            )
        case .topRight:
            return CGRect(
                x: frame.minX,
                y: frame.maxY - height,
                width: width,
                height: height
            )
        case .bottomLeft:
            return CGRect(
                x: frame.maxX - width,
                y: frame.minY,
                width: width,
                height: height
            )
        case .bottomRight:
            return CGRect(
                x: frame.minX,
                y: frame.minY,
                width: width,
                height: height
            )
        }
    }
//    
//    private func updateFrame(oldFrame: CGRect, newFrame: CGRect) {
//        
//        let scaleX = newFrame.width / max(oldFrame.width, 0.001)
//        let scaleY = newFrame.height / max(oldFrame.height, 0.001)
//        let oldMin = oldFrame.origin
//        let newMin = newFrame.origin
//        
//        let updated = image
//
//    }
    
    // MARK: - Draw Contour
    
    private func setupContourLayer() {
        contourLayer.fillColor = UIColor.clear.cgColor
        contourLayer.strokeColor = UIColor.rail.withAlphaComponent(0.8).cgColor
        contourLayer.lineWidth = 10.0
        contourLayer.lineJoin = .round
        contourLayer.lineCap = .round
        layer.addSublayer(contourLayer)
    }

    private func updateContourLayer() {
        contourLayer.frame = bounds
        guard !isEditingEnabled else {
            contourLayer.isHidden = true
            contourLayer.path = nil
            return
        }
        guard !canvasImage.hidesAutoRail else {
            contourLayer.isHidden = true
            contourLayer.path = nil
            return
        }
        guard let points = canvasImage.subjectContour?.points, points.count > 1 else {
            contourLayer.isHidden = true
            contourLayer.path = nil
            return
        }

        let offset = canvasImage.frame.origin
        let localPoints = points.map { point in
            CGPoint(x: point.x - offset.x, y: point.y - offset.y)
        }

        let path = UIBezierPath()
        path.move(to: localPoints[0])
        for point in localPoints.dropFirst() {
            path.addLine(to: point)
        }
        if canvasImage.subjectContour?.isLoop == true {
            path.close()
        }

        contourLayer.isHidden = false
        contourLayer.path = path.cgPath
    }
}
