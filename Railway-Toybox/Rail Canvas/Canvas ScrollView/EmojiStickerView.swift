//
//  EmojiStickerView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/25.
//

import UIKit

final class EmojiStickerView: UILabel {

    init(emoji: String, fontSize: CGFloat = 44) {
        super.init(frame: .zero)
        text = emoji
        font = .systemFont(ofSize: fontSize)
        textAlignment = .center
        backgroundColor = .clear
        isUserInteractionEnabled = true
        numberOfLines = 1
        sizeToFit()

        bounds = bounds.insetBy(dx: -8, dy: -8)

        addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:))))
        addGestureRecognizer(UIRotationGestureRecognizer(target: self, action: #selector(handleRotate(_:))))
        addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:))))
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func handlePan(_ g: UIPanGestureRecognizer) {
        let t = g.translation(in: superview)
        center = CGPoint(x: center.x + t.x, y: center.y + t.y)
        g.setTranslation(.zero, in: superview)
    }

    @objc private func handleRotate(_ g: UIRotationGestureRecognizer) {
        transform = transform.rotated(by: g.rotation)
        g.rotation = 0
    }

    @objc private func handlePinch(_ g: UIPinchGestureRecognizer) {
        transform = transform.scaledBy(x: g.scale, y: g.scale)
        g.scale = 1
    }
}
