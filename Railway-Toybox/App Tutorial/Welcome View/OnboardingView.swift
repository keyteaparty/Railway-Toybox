//
//  WelcomView.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/23.
//

import SwiftUI

struct OnboardingView: View {
    
    @State private var page: Int? = 0
    
    var body: some View {
        //TabView(selection: $page) {
        ScrollView(.horizontal) {
            HStack {
                WelcomeView(page: $page)
                    .id(0)
                    .containerRelativeFrame(.horizontal)

                WhoThisAppForView(page: $page)
                    .id(1)
                    .containerRelativeFrame(.horizontal)

                GetStartedView()
                    .id(2)
                    .containerRelativeFrame(.horizontal)
            }
            .scrollTargetLayout()
        }
        .scrollPosition(id: $page)
        .scrollTargetBehavior(.paging)
        .background {
            Group {
                if page == 2 {
                    Rectangle()
                        .fill(.regularMaterial)
                } else {
                    Rectangle()
                        .fill(.background)
                }
            }
            .ignoresSafeArea()
        }
        .animation(.smooth, value: page)
    }
}

private struct WelcomeView: View {
    
    @Binding var page: Int?
    
    private let description = """
                This app lets you freely draw railways with Apple Pencil and view them in 3D.
                You can also place your creations in your space using AR.
                """
    
    var body: some View {
        GeometryReader { proxy in
            Color.clear
                .overlay(alignment: .top) {
                    VStack {
                        WelcomeRailwayContainerView()
                            .frame(height: proxy.size.height / 1.4)
                    }
                }
                .overlay(alignment: .bottom) {
                    VStack(spacing: 24) {
                        //Spacer(minLength: 0)
                        
                        Text("Welcome!")
                            .font(.system(size: 70, weight: .bold))
                        
                        Text(description)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .font(.system(size: 30).weight(.medium))
                            .minimumScaleFactor(0.4)
                        
                        Button {
                            page = 1
                        } label: {
                            Text("Next")
                                .font(.title.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.init(top: 16, leading: 22, bottom: 16, trailing: 22))
                                .background(.blue, in: .capsule)
                        }
                        .buttonStyle(.scale(scale: 1.2))
                        .padding(.vertical, 32)
                    }
                    .padding(.horizontal, 80)
                    .padding(.top, 100)
                    .background {
                        LinearGradient(
                            stops: [
                                .init(color: gradientColor, location: 0.7),
                                .init(color: .clear, location: 1)
                            ],
                            startPoint: .bottom,
                            endPoint: .top)
                    }
                }
        }
    }
    
    private var gradientColor: Color {
        Color(uiColor: .systemBackground)
    }
}


private struct WhoThisAppForView: View {
    
    @Binding var page: Int?
    
    var body: some View {
        VStack(alignment: .center, spacing: 0) {
            Spacer(minLength: 32)
            
            Text("The Idea Behind This App")
                .font(.system(size: 42, weight: .bold))
            
            Spacer(minLength: 0)
            
            VStack(alignment: .leading, spacing: 50) {
                content(
                    title: "💡 Why This App Was Created",
                    description: "When I was a child, I loved playing with railway toys. I created this app because I wanted to share that joy with children who face physical limitations in their play environment."
                )
                
                content(
                    title: "🏠 For Children with Limited Space to Play",
                    description: "To play freely, a wide space is often needed. However, for children living in densely populated cities or apartments, securing enough space to play is not always easy."
                )
                
                content(
                    title: "🧱 For Children with Limited Parts at Hand",
                    description: "Turning imagination into reality requires enough parts. But it’s not always possible to have everything you need, and sometimes ideas cannot fully take shape."
                )
            }
            .minimumScaleFactor(0.4)
            
            Spacer(minLength: 0)
            
            Button {
                page = 2
            } label: {
                Text("Next")
                    .font(.title.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.init(top: 16, leading: 22, bottom: 16, trailing: 22))
                    .background(.blue, in: .capsule)
            }
            .buttonStyle(.scale(scale: 1.2))
            .frame(maxWidth: .infinity)
            //.padding(.bottom, 100)
            
            Spacer(minLength: 32)
        }
        .padding(.horizontal, 100)
    }
    
    private func content(title: String, description: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 30, weight: .bold))
            Text(description)
                .font(.system(size: 24))
                .lineSpacing(8)
        }
    }
}

private struct GetStartedView: View {
    
    @Environment(TutorialCoordinator.self) private var tutorial
    
    var body: some View {
        VStack(spacing: 64) {
            
            Spacer()
            
            Text("Your Canvas is ready.\nLet's get started.")
                .font(.system(size: 34, weight: .bold))
                .multilineTextAlignment(.center)
                .lineSpacing(12)
            
            Button {
                Task {
                    await MainActor.run {
                        tutorial.isWelcomeRailwayViewVisible = false
                    }
                    
                    guard tutorial.isInStep(.onboarding) else { return }
                    await tutorial.incrementStep()
                }
            } label: {
                Text("Start")
                    .font(.title.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 120, height: 120)
                    .background(.blue, in: .circle)
            }
            .buttonStyle(.scale(scale: 1.2))
            //.padding(.bottom, 100)
            
            Spacer()
        }
        .padding(.horizontal, 100)
        //.frame(maxWidth: .infinity)
        
    }
}

#Preview {
    WelcomeView(page: .constant(1))
        .environment(TutorialCoordinator())
}

#Preview {
    OnboardingView()
        .environment(TutorialCoordinator())
}
