//
//  CGRect.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/26.
//

import UIKit

extension CGRect {
    
    func centerScaled(by scale: CGFloat) -> CGRect {
        let width = self.size.width * scale
        let height = self.size.height * scale
        let size = CGSize(width: width, height: height)
        
        let origin = CGPoint(
            x: self.minX + self.width * (1 - scale) / 2,
            y: self.minY + self.height * (1 - scale) / 2)
        
        return CGRect(origin: origin, size: size)
    }
    
    func clamped(to bounds: CGRect) -> CGRect {
        
        var dx: CGFloat = 0
        var dy: CGFloat = 0
        
        if minX < bounds.minX {
            dx = bounds.minX - minX
        } else if maxX > bounds.maxX {
            dx = bounds.maxX - maxX
        }
        
        if minY < bounds.minY {
            dy = bounds.minY - minY
        } else if maxY > bounds.maxY {
            dy = bounds.maxY - maxY
        }
        
        return offsetBy(dx: dx, dy: dy)
    }
    
    static func aspectFitFrame(for image: UIImage, in viewBounds: CGRect) -> CGRect {

        let imageWidth = image.size.width
        let imageHeight = image.size.height

        let viewWidth = viewBounds.width
        let viewHeight = viewBounds.height

        let scaleX = viewWidth / imageWidth
        let scaleY = viewHeight / imageHeight

        let scale = min(scaleX, scaleY)

        let displayWidth = imageWidth * scale
        let displayHeight = imageHeight * scale

        let originX = (viewWidth - displayWidth) / 2 + viewBounds.minX
        let originY = (viewHeight - displayHeight) / 2 + viewBounds.minY

        return CGRect(
            x: originX, y: originY,
            width: displayWidth, height: displayHeight)
    }
    
    func expanded(toMinimumArea minArea: CGFloat) -> CGRect {
        let currentArea = width * height
        
        guard currentArea > 0, currentArea < minArea else {
            return self
        }
        
        let scale = sqrt(minArea / currentArea)
        
        let newWidth = width * scale
        let newHeight = height * scale
        
        let center = CGPoint(x: midX, y: midY)
        
        return CGRect(
            x: center.x - newWidth / 2,
            y: center.y - newHeight / 2,
            width: newWidth,
            height: newHeight
        )
    }
}

