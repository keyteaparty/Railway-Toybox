//
//  CanvasTutorialView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/23.
//

import SwiftUI
import TipKit

struct CanvasTutorialView: View {
    
    private let items: [TutorialListItem] = [
        .init(systemImage: "pencil.and.scribble", content: "Draw a loop with Apple Pencil, such as a circle, star, or heart."),
        .init(systemImage: "arkit", content: "When your shape is ready, tap “View AR” in the bottom right."),
        .init(systemImage: "wrench.and.screwdriver", content: "You can choose tools from the bottom of the screen"),
        .init(systemImage: "hand.draw", content: "Pinch to zoom and drag to move around the canvas."),
    ]
    
    var body: some View {
        TutorialListView(title: "How to use this canvas?", items: items) {
            //try? Tips.resetDatastore()
            try? Tips.configure()
        }
    }
}
