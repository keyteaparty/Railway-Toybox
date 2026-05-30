//
//  ARTutorialView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/23.
//

import SwiftUI

struct ARTutorialView: View {
    
    @Environment(TutorialCoordinator.self) private var tutorial
    
    private let items: [TutorialListItem] = [
        .init(systemImage: "hand.point.up.braille", content: "Tap on a surface to place your railway."),
        .init(systemImage: "hand.draw", content: "Pinch to scale and drag to rotate the railway."),
        .init(systemImage: "tachometer", content: "Change the train’s speed with the lever in bottom right on the screen."),
        .init(systemImage: "switch.2", content: "Switch tracks with the picker in the bottom left on the screen."),
    ]
    
    var body: some View {
        TutorialListView(title: "Viewing Your Railway in AR", items: items)
    }
}
