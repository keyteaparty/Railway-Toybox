//
//  HowToUseCanvasView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/23.
//

import SwiftUI

struct TutorialListItem {
    var systemImage: String
    var content: String
}

struct TutorialListView: View {
    
    @Environment(\.dismiss) private var dismiss
    @Environment(TutorialCoordinator.self) private var tutorial
    @Environment(\.dynamicTypeSize) private var typeSize
    
    var title: String
    var items: [TutorialListItem]
    var onConfirm: () -> Void = {}
    
    var body: some View {
        VStack {
            Spacer()
            
            Text(title)
                .font(.largeTitle.weight(.bold))
            
            Spacer()
            
            VStack(alignment: .leading, spacing: 24) {
                ForEach(items, id: \.content) { item in
                    procedureRow(
                        systemImage: item.systemImage,
                        content: item.content)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 32)
            .padding(.trailing, 32)
            
            Spacer()
            okButton
        }
        .padding(.bottom)
        .padding()
    }
    
    private func procedureRow(systemImage: String, content: String) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 26))
                .fontWeight(.medium)
                .frame(width: 100, alignment: .center)

            Text(content)
                .font(.system(size: 22))
        }
    }
    
    private var okButton: some View {
        Button {
            onConfirm()
            dismiss()
        } label: {
            Text("OK")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 400)
                .padding(.vertical, 14)
                .background(.blue, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.scale(scale: 1.02))
    }
}

#Preview {
    Color.green.opacity(0.8).sheet(isPresented: .constant(true)) {
        CanvasTutorialView()
    }
    .environment(TutorialCoordinator())
}
