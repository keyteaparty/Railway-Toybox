//
//  ScaleButtonStyle.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/21.
//

import SwiftUI

struct ScaleButtonStyle: ButtonStyle {
    
    var scale: CGFloat
    var isActive: Bool
    @Binding var isPressed: Bool
    
    init(scale: CGFloat = 1.1, isActive: Bool = true, isPressed: Binding<Bool> = .constant(true)) {
        self.isActive = isActive
        self._isPressed = isPressed
        self.scale = scale
    }
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && isActive ? scale : 1.0)
            .animation(.smooth(duration: 0.3), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, newValue in
                isPressed = newValue
            }
    }
}

extension ButtonStyle where Self == ScaleButtonStyle {
    static func scale(scale: CGFloat, isActive: Bool = true, isPressed: Binding<Bool> = .constant(true)) -> some ButtonStyle {
        ScaleButtonStyle(scale: scale, isActive: isActive, isPressed: isPressed)
    }
}
