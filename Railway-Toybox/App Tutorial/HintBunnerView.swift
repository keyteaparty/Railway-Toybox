//
//  HintBunnerView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/23.
//

import SwiftUI

struct HintBannerView: View {
    
    @Environment(RailCanvasSession.self) private var session
    @Environment(TutorialCoordinator.self) private var tutorial
    @Environment(CanvasImagePlacer.self) private var placer
    
    var hint: UsageHint?
    
    var body: some View {
        VStack {
            if let displayHint {
                HintBanner(hint: displayHint)
                    .id(displayHint)
                    .transition(.blurReplace.animation(.bouncy))
            }
            Spacer()
        }
    }
    
    private var displayHint: UsageHint? {
        if let sessionHint = session.temporaryHint {
            return sessionHint
        }
        if placer.isPlacingImage {
            return .placingImage
        }
        if let hint {
            return hint
        }
        if let tutorialHint = tutorial.bannerHint {
            return tutorialHint
        }
        return nil
    }
}

private struct HintBanner: View {
    
    var hint: UsageHint
    
    private let shape = RoundedRectangle(cornerRadius: 22)
    
    var body: some View {
        VStack(alignment: .leading) {
            if hint.hasTitle {
                Text("Hint")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.background.secondary)
            }
            
            Text(hint.description)
                .font(.body)
                .fontWeight(.medium)
                .foregroundStyle(.background)
        }
        .padding(.init(top: 16, leading: 28, bottom: 16, trailing: 28))
        .background(backgroundColor, in: shape)
        .overlay(.gray, in: shape.stroke(lineWidth: 1))
    }
    
    private var backgroundColor: Color {
        switch hint.hintType {
        case .message:
                .gray.opacity(0.7)
        case .tutorial:
                .primary.opacity(0.7)
        }
    }
}

enum HintType {
    case message
    case tutorial
}

enum UsageHint {
    
    case drawLoop
    case tapARButton
    case niceLoop
    case tapSurface
    case hereIsYourRailway
    case slideUpLever
    case thereItGoes
    case closeAR
    
    case placingImage
    case tapSurface2
    case smallStroke
    case highDensityStroke
    
    var description: String {
        switch self {
        case .drawLoop:
            "Draw a loop with Apple Pencil (circle, star, heart…)."
        case .niceLoop:
            "Great!"
        case .tapARButton:
            "Tap “View AR” in the bottom right to see your railway in AR."
        case .tapSurface, .tapSurface2:
            "Tap surface to place your railway."
        case .hereIsYourRailway:
            "Here’s your railway!"
        case .slideUpLever:
            "Slide the lever up to start the train."
        case .thereItGoes:
            "There it goes!!"
        case .closeAR:
            "When you’re done, tap the × in the top left to return to the canvas."
        case .placingImage:
            "Tap where you want to place the image."
        case .highDensityStroke:
            "The rail spacing is too tight!"
        case .smallStroke:
            "The stroke is too short!"
        }
    }
    
    var hasTitle: Bool {
        switch self {
        case .drawLoop, .tapARButton, .tapSurface, .slideUpLever, .closeAR:
            true
        case .niceLoop, .hereIsYourRailway, .thereItGoes, .placingImage, .tapSurface2 , .smallStroke, .highDensityStroke:
            false
        }
    }
    
    var hintType: HintType {
        switch self {
        case .drawLoop, .tapARButton, .tapSurface, .slideUpLever, .closeAR, .niceLoop, .hereIsYourRailway, .thereItGoes, .placingImage:
                .tutorial
        case .tapSurface2 , .smallStroke, .highDensityStroke:
                .message
        }
    }
}
