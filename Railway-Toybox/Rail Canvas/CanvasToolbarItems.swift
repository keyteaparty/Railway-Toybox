//
//  CanvasToolsView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/22.
//

import SwiftUI
import PhotosUI
import PencilKit
import TipKit

struct CanvasToolbarItems: View {
    
    @Environment(CanvasImagePlacer.self) private var placer
    @Environment(RailCanvasSession.self) private var session
    @Environment(TutorialCoordinator.self) private var tutorial
    
    @Environment(\.undoManager) private var undoManager
    
    @State private var currentTool: CanvasTool = .railPen
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isPhotosPickerVisible: Bool = false
    @State private var isSceneryPopoverPresented: Bool = false
    
    @Namespace private var namespace
    
    var body: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if iStandardButtonsVisible {
                viewARButton
            }
        }
        .overlay(alignment: .bottom) {
            if iStandardButtonsVisible {
                canvasToolPicker
            }
        }
        .overlay(alignment: .bottomLeading) {
            if isImageButtonsVisible && iStandardButtonsVisible {
                addImageButton
            }
        }
        .overlay(alignment: .topLeading) {
            if isImageButtonsVisible && iStandardButtonsVisible {
                toggleVisibleImagesControlPanelButton
            }
        }
        .overlay(alignment: .topLeading) {
            if isCanvasImageEditing {
                cancelImageEditButton
            }
        }
        .overlay(alignment: .topTrailing) {
            if iStandardButtonsVisible {
                HStack(spacing: 16) {
                    optionsButton
                    //undoButtons
                }
            }
        }
        .overlay(alignment: .topLeading) {
            if isPlacingImage {
                cancelPlacingImageButton
            }
        }
        .padding()
        .photosPicker(isPresented: $isPhotosPickerVisible, selection: $selectedPhotoItem)
        .onChange(of: selectedPhotoItem) {
            loadSelectedPhoto()
        }
        .onAppear {
            session.scrollView?.updateSceneryStickers()
        }
    }
    
    private var isARViewAvailable: Bool {
        session.isARViewAvailable
    }
    
    private var isImageButtonsVisible: Bool {
        if let id = tutorial.stepID, tutorial.isInTutorial {
            return id >= 9
        } else {
            return true
        }
    }
    
    private var isPlacingImage: Bool {
        placer.isPlacingImage
    }
    
    private var isCanvasImageEditing: Bool {
        session.isCanvasImageEditing
    }
    
    private var iStandardButtonsVisible: Bool {
        !(isPlacingImage || isCanvasImageEditing)
    }
    
    private var cancelPlacingImageButton: some View {
        Button {
            placer.cancelPlacing()
        } label: {
            Label("Cancel", systemImage: "xmark")
                .font(.headline)
                .padding(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
                .background(.regularMaterial, in: .capsule)
                .overlay(.background, in: .capsule.stroke(lineWidth: 1))
                .shadow(color: .black.opacity(0.15), radius: 10)
        }
        .buttonStyle(.scale(scale: 1.2))
        .transition(.blurReplace.animation(.bouncy))
    }
    
    private var cancelImageEditButton: some View {
        Button {
            for image in session.images {
                image.isEditing = false
            }
        } label: {
            Label("End Edit", systemImage: "xmark")
                .font(.headline)
                .padding(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
                .background(.regularMaterial, in: .capsule)
                .overlay(.background, in: .capsule.stroke(lineWidth: 1))
                .shadow(color: .black.opacity(0.15), radius: 10)
        }
        .buttonStyle(.scale(scale: 1.2))
        .transition(.blurReplace.animation(.bouncy))
    }
    
    private var viewARButton: some View {
        Button {
            if tutorial.isInTutorial && !tutorial.isInStep(.tapARButton) {
                return
            }
            guard session.isARViewAvailable else { return }
            
            session.isARRailWorldViewVisible.toggle()
            
            Task {
                guard tutorial.isInStep(.tapARButton) else { return }
                await tutorial.incrementStep()
            }
        } label: {
            Label("View AR", systemImage: "arkit")
                .font(.title3.weight(.semibold))
                .padding(.init(top: 18, leading: 22, bottom: 18, trailing: 22))
                .background(.regularMaterial, in: .capsule)
                .background(.purple.opacity(isARViewAvailable ? 0.3 : 0), in: .capsule)
                .overlay(.background, in: .capsule.stroke(lineWidth: 1))
                .opacity(isARViewAvailable ? 1 : 0.5)
                .compositingGroup()
                .shadow(color: ARViewButtonShadowColor, radius: 10)
        }
        .buttonStyle(.scale(scale: 1.2))
        .transition(.blurReplace.animation(.bouncy))
    }
    
    private var ARViewButtonShadowColor: Color {
        isARViewAvailable ? .purple.opacity(0.7) : .clear
    }
    
    private var canvasToolPicker: some View {
        HStack(spacing: 0) {
            canvasToolButton(for: .railPen)
            canvasToolButton(for: .vectorEraser)
        }
        .disabled(session.isCanvasToolsDisabled)
        .opacity(session.isCanvasToolsDisabled ? 0.4 : 1.0)
        .padding(.init(top: 6, leading: 8, bottom: 6, trailing: 8))
        .background(.regularMaterial, in: .capsule)
        .overlay(.background, in: .capsule.stroke(lineWidth: 1))
        .transition(.blurReplace.animation(.bouncy))
    }
    
    @ViewBuilder
    private func canvasToolButton(for tool: CanvasTool) -> some View {
        let isSelected = (currentTool == tool)
        Button {
            currentTool = tool
            session.canvas?.tool = tool.pkTool
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tool.systemImage)
                    .font(.title2)
                Text(tool.name)
            }
            .font(.body.weight(isSelected ? .semibold : .medium))
            .frame(width: 100, height: 80)
            .contentShape(.rect)
            .background {
                if isSelected {
                    Capsule()
                        .fill(.quinary)
                        .matchedTransitionSource(id: "tool", in: namespace)
                }
            }
        }
        .buttonStyle(.scale(scale: 1.2))
        .animation(.bouncy, value: tool)
        .transition(.blurReplace.animation(.bouncy))
    }
    
    @ViewBuilder
    private var addImageButton: some View {
        if !session.isImagesControlPanelVisible {
            Button {
                isPhotosPickerVisible.toggle()
            } label: {
                Label("Add Image", systemImage: "photo.badge.plus")
                    .font(.headline)
                    .padding(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
                    .background(.regularMaterial, in: .capsule)
                    .overlay(.background, in: .capsule.stroke(lineWidth: 1))
                    .shadow(color: .black.opacity(0.15), radius: 10)
            }
            .buttonStyle(.scale(scale: 1.2))
            .transition(.blurReplace.animation(.bouncy))
        }
    }
    
    private func loadSelectedPhoto() {
        //print("Load Image.")
        guard let selectedPhotoItem else { return }
        Task {
            if let data = try? await selectedPhotoItem.loadTransferable(type: Data.self),
               let uiImage = UIImage(data: data) {
                await MainActor.run {
                    placer.placeImage(uiImage)
                }
            }
        }
    }
    
    @ViewBuilder
    private var toggleVisibleImagesControlPanelButton: some View {
        if !session.isImagesControlPanelVisible {
            Button {
                session.isImagesControlPanelVisible.toggle()
            } label: {
                Label("Show Images Panel", systemImage: "sidebar.right")
                    .font(.headline)
                    .padding(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
                    .background(.regularMaterial, in: .capsule)
                    .overlay(.background, in: .capsule.stroke(lineWidth: 1))
                    .shadow(color: .black.opacity(0.15), radius: 10)
            }
            .buttonStyle(.scale(scale: 1.2))
            .transition(.blurReplace.animation(.bouncy))
        }
    }
    
    private var undoButtons: some View {
        HStack(spacing: 16) {
            let canUndo = undoManager?.canUndo ?? false
            undoButton(isUndo: true)
                .opacity(canUndo ? 1.0 : 0.4)
                .disabled(!canUndo)
            
            Divider()
                .frame(height: 20)
            
            let canRedo = undoManager?.canRedo ?? false
            undoButton(isUndo: false)
                .opacity(canRedo ? 1.0 : 0.4)
                .disabled(!canRedo)
        }
        .padding(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
        .background(.regularMaterial, in: .capsule)
        .overlay(.background, in: .capsule.stroke(lineWidth: 1))
        .shadow(color: .black.opacity(0.15), radius: 10)
    }
    
    private func undoButton(isUndo: Bool) -> some View {
        Button {
            if isUndo {
                undoManager?.undo()
            } else {
                undoManager?.redo()
            }
        } label: {
            Image(systemName: isUndo ? "arrow.uturn.backward" : "arrow.uturn.forward")
                .font(.headline)
                .contentShape(.rect)
        }
        .buttonStyle(.scale(scale: 1.2))
    }
    
    private var optionsButton: some View {
        Button {
            isSceneryPopoverPresented.toggle()
        } label: {
            Label("Options", systemImage: "gear")
                .font(.headline)
                .padding(.init(top: 12, leading: 16, bottom: 12, trailing: 16))
                .background(.regularMaterial, in: .capsule)
                .overlay(.background, in: .capsule.stroke(lineWidth: 1))
                .shadow(color: .black.opacity(0.15), radius: 10)
        }
        .buttonStyle(.scale(scale: 1.2))
        .transition(.blurReplace.animation(.bouncy))
        .popover(isPresented: $isSceneryPopoverPresented, arrowEdge: .top) {
            CanvasOptionsView()
        }
        .popoverTip(DrawWithFingerTip(), arrowEdge: .top)
    }
}

struct DrawWithFingerTip: Tip {
    var title: Text {
        Text("Draw with Your Finger")
    }
    
    var message: Text? {
        Text("You can draw directly with your finger on the canvas, even without an Apple Pencil.")
    }
    
    var image: Image? {
        Image(systemName: "hand.draw")
    }
}

#Preview {
    CanvasToolbarItems()
        .environment(RailCanvasSession())
}
