//
//  ImageControlRow.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/14.
//

import SwiftUI

struct ImageControlRow: View {
    
    var image: CanvasImage
    var automaticallyHidingPanel: Bool
    
    init(for image: CanvasImage, automaticallyHidingPanel: Bool = false) {
        self.image = image
        self.automaticallyHidingPanel = automaticallyHidingPanel
    }
    
    @Environment(RailCanvasSession.self) private var session
    
    private let shape = RoundedRectangle(cornerRadius: 12)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(uiImage: image.image)
                .resizable()
                .scaledToFit()
                .clipShape(.rect(cornerRadius: 10))
                .frame(maxHeight: 300)
                .padding(.bottom, 4)
                .onTapGesture {
                    session.scrollView?.zoomForCanvasImage(image)
                }
            
            HStack(spacing: 8) {
                
                Button(role: .destructive) {
                    withAnimation(.smooth) {
                        session.images.removeAll { $0.id == image.id }
                    }
                    hidePanelIfNeeded()
                } label: {
                    controlButtonLabel("Delete", systemImage: "trash")
                }
                
                Button {
                    toggleEdit()
                } label: {
                    controlButtonLabel("Scale & Move", systemImage: "arrow.down.backward.and.arrow.up.forward")
                }
            }
            .labelStyle(.iconOnly)
            
            toggleAutoRailGeneratingButton
        }
        .padding(16)
        .background(.background.opacity(0.4))
        .overlay(.background.quaternary, in: shape.stroke(lineWidth: 1))
        .clipShape(shape)
        .transition(.scale(0.97).combined(with: .opacity).animation(.bouncy))
    }
    
    private func controlButtonLabel(_ title: String, systemImage: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage)
            Text(title)
        }
        .font(.footnote.weight(.bold))
        .frame(maxWidth: .infinity, maxHeight: 40, alignment: .center)
        .foregroundStyle(.primary)
        .padding(8)
        .background(.tertiary, in: .capsule)
        .overlay(.quaternary, in: .capsule.stroke(lineWidth: 1))
    }
    
    private var toggleAutoRailGeneratingButton: some View {
        Button {
            guard image.subjectImage != nil, image.subjectContour != nil else {
                return
            }
            image.hidesAutoRail.toggle()
            hidePanelIfNeeded()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "wand.and.sparkles")
                    .font(.title3)
                    .fontWeight(.bold)
                
                VStack(alignment: .leading, spacing: 0) {
                    Text("Automatic Rail Generating")//, systemImage: "")
                        .font(.callout)
                        .fontWeight(.medium)
                    Text(image.hidesAutoRail ? "Off" : "On")
                        .font(.callout)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .foregroundStyle(.primary)
            .padding(.leading, 20)
            .background(.tertiary, in: .capsule)
            .overlay(.quaternary, in: .capsule.stroke(lineWidth: 1))
            .tint(image.hidesAutoRail ? .gray : .purple)
        }
    }
    
    private func toggleEdit() {
        
        for image in session.images {
            image.isEditing = false
        }
        image.isEditing = true
        hidePanelIfNeeded()
    }
    
    private func hidePanelIfNeeded() {
        if automaticallyHidingPanel {
            session.isImagesControlPanelVisible = false
        }
    }
}
