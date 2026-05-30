//
//  ControlRailPicker.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/21.
//

import SwiftUI

struct ControlRailPicker: View {
    
    var colors: [Color]
    
    @Binding var selection: Int
    
    @Namespace private var namespace
    
    var body: some View {
        HStack {
            ForEach(colors.indices, id: \.self) { i in
                pickerButton(id: i, color: colors[i])
            }
        }
        .padding(6)
        .background(.regularMaterial, in: .capsule)
        .overlay(.background, in: .capsule.stroke(lineWidth: 1))
        .shadow(color: shadowColor, radius: 16)
    }
    
    @ViewBuilder
    private func pickerButton(id: Int, color: Color) -> some View {
        let isSelected = (selection == id)
        Button {
            selection = id
        } label: {
            Text("Rail \(id + 1)")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(color)
                .padding(.init(top: 16, leading: 24, bottom: 16, trailing: 24))
                .background {
                    if isSelected {
                        Capsule()
                            .foregroundStyle(color.opacity(0.1))
                            .overlay(color.quinary, in: .capsule.stroke(lineWidth: 1))
                            .matchedGeometryEffect(id: "selection", in: namespace)
                    }
                }
        }
        .buttonStyle(.scale(scale: 0.95))
        .animation(.smooth(duration: 0.3), value: selection)
    }
    
    private var currentColor: Color {
        if colors.isEmpty {
            return .black
        }
        return colors[selection]
    }
    
    private var shadowColor: Color {
        currentColor.opacity(0.7)
    }
}

#Preview {
    ControlRailPicker(colors: [.blue, .red, .green], selection: .constant(0))
}
