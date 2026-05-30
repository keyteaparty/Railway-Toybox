//
//  ImageControlPanelView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/14.
//

import SwiftUI
import PhotosUI

struct ImageControlPanel: View {
    
    @Environment(CanvasImagePlacer.self) private var placer
    @Environment(RailCanvasSession.self) private var session
    @Environment(TutorialCoordinator.self) private var tutorial
    
    @State private var canvasInteractionEnabled: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isPhotosPickerVisible: Bool = false
    
    private let panelWidth: CGFloat = 370
    private let shape = RoundedRectangle(cornerRadius: .pi * 10)
    
    private var isVisible: Bool {
        session.isImagesControlPanelVisible
        && !session.isCanvasImageEditing
        && !(session.canvasImagePlacer?.isPlacingImage ?? false)
    }
    
    var body: some View {
        ZStack(alignment: .leading) {
            
            if isVisible && !canvasInteractionEnabled {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .onTapGesture {
                        session.isImagesControlPanelVisible.toggle()
                    }
            }
            
            if isVisible {
                imagesScrollView
                    .contentMargins(.vertical, 60)
                    .overlay(alignment: .topTrailing) {
                        hideButton
                    }
                    .overlay(alignment: .bottom) {
                        addImageButton
                    }
                    .padding()
                    .background(.regularMaterial, in: shape)
                    .overlay(.background, in: shape.stroke(lineWidth: 1))
                    .shadow(color: .black.opacity(0.15), radius: 10)
                    .padding(16)
                    .frame(width: panelWidth, alignment: .leading)
                    .transition(.move(edge: .leading))
            }
        }
        .animation(.smooth(duration: 0.35), value: isVisible)
        .onChange(of: session.geometrySize) { _, newValue in
            if tutorial.isInTutorial {
                return
            }
            let visible = newValue.width > newValue.height
            canvasInteractionEnabled = visible
        }
        .photosPicker(isPresented: $isPhotosPickerVisible, selection: $selectedPhotoItem)
        .onChange(of: selectedPhotoItem) {
            loadSelectedPhoto()
        }
    }
    
    private var imagesScrollView: some View {
        ScrollView {
            if session.images.isEmpty {
                firstImageButton
            } else {
                VStack(spacing: 12) {
                    ForEach(session.images) { image in
                        ImageControlRow(for: image, automaticallyHidingPanel: !canvasInteractionEnabled)
                    }
                }
            }
        }
    }
    
    private var hideButton: some View {
        Button {
            session.isImagesControlPanelVisible.toggle()
        } label: {
            Label("Hide", systemImage: "sidebar.right")
                .font(.headline)
                .padding(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
                .background(.regularMaterial, in: .capsule)
                .overlay(.background, in: .capsule.stroke(lineWidth: 1))
        }
        .buttonStyle(.scale(scale: 1.2))
    }
    
    @ViewBuilder
    private var firstImageButton: some View {
        let shape = RoundedRectangle(cornerRadius: 20)
        Button {
            isPhotosPickerVisible.toggle()
        } label: {
            VStack(spacing: 10) {
                Image(systemName: "photo.badge.plus")
                    .font(.title)
                Text("Add Image")
                    .font(.title3)
            }
            .fontWeight(.medium)
            .frame(width: 270, height: 270)
            .background(.quinary, in: shape)
            .overlay(.tertiary, in: shape.stroke(lineWidth: 1))
            .tint(.primary)
        }
    }
    
    @ViewBuilder
    private var addImageButton: some View {
        if !session.images.isEmpty {
            Button {
                isPhotosPickerVisible.toggle()
            } label: {
                Label("Add Image", systemImage: "photo.badge.plus")
                    .font(.headline)
                    .padding(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
                    .background(.regularMaterial, in: .capsule)
                    .overlay(.background, in: .capsule.stroke(lineWidth: 1))
            }
            .buttonStyle(.scale(scale: 1.2))
        }
    }
    
    private func loadSelectedPhoto() {
        //print("Load image.")
        guard let selectedPhotoItem else { return }
        Task {
            if let data = try? await selectedPhotoItem.loadTransferable(type: Data.self),
               let uiImage = UIImage(data: data) {
                await MainActor.run {
                    placer.placeImage(uiImage)
                    
                    if !canvasInteractionEnabled {
                        session.isImagesControlPanelVisible = false
                    }
                }
            }
        }
    }
}
