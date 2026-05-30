//
//  EndTutorialView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/24.
//

import SwiftUI

struct EndTutorialView: View {
    
    @Environment(\.dismiss) private var dismiss
    @Environment(TutorialCoordinator.self) private var tutorial
    
    var body: some View {
        VStack(alignment: .leading) {
            
            Spacer()
            
            Text("Well done! 🎉")
                .font(.largeTitle.weight(.bold))
                .frame(maxWidth: .infinity)
            
            Spacer()
            
            messageText("You’ve now learned the basics of this app.")
            messageText("Try different shapes and create your own unique railway.")
            
            Spacer()
            
            messageText("There’s one more fun way to play.")
            messageText("Tap “Add Image” in the bottom left to add an image to the canvas.")
            messageText("In some cases, the app can automatically detect shapes and generate tracks from the image.")
            
            Spacer()
            
            messageText("Feel free to experiment with different images and see what happens.")
            
            Spacer()
            
            messageText("Thanks for trying it out — and have fun!")
            
            Spacer()
            
            okButton
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 48)
        .padding(.bottom)
        .padding()
    }
    
    private func messageText(_ content: String) -> some View {
        Text(content)
            .font(.system(size: 22))
            .fontWeight(.regular)
    }
    
    private var okButton: some View {
        Button {
            tutorial.endTutorial()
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
    Color.green.sheet(isPresented: .constant(true)) {
        
        EndTutorialView()
    }
    .environment(TutorialCoordinator())
}
