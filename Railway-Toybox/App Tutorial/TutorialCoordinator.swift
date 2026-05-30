//
//  HintController.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/23.
//

import SwiftUI

@Observable
class TutorialCoordinator {

    var stepID: Int?
    var step: TutorialStep?

    var isOnboardingViewVisible: Bool = false
    var isWelcomeRailwayViewVisible: Bool = false
    var isCanvasTutorialSheetVisible: Bool = false
    var isARTutorialSheetVisible: Bool = false
    var isEndTutorialSheetVisible: Bool = false
    var bannerHint: UsageHint? = nil
    
    var isInTutorial: Bool {
        stepID != nil
    }
    
    func isInStep(_ step: TutorialStep) -> Bool {
        isInTutorial && self.step == step
    }

    func startTutorial() {
        guard stepID == nil else {
            //print("Tutorial has already started")
            return
        }
        stepID = 1
        step = .onboarding
        isOnboardingViewVisible = true
    }
    
    func endTutorial() {
        step = nil
        stepID = nil
    }
    
    func incrementStep() async {
        guard stepID != nil else {
            //print("Tutorial has not started yet.")
            return
        }
        
        if let step, step == .drawLoop || step == .slideUpLever || step == .tapSurface {
            await MainActor.run {
                switch step {
                case .drawLoop:
                    bannerHint = .niceLoop
                case .tapSurface:
                    bannerHint = .hereIsYourRailway
                case .slideUpLever:
                    bannerHint = .thereItGoes
                default:
                    break
                }
            }
            let duration = hintSleepDuration(for: step)
            try? await Task.sleep(for: .seconds(duration))
        }
        
        await MainActor.run {
            
            let new = stepID! + 1
            stepID = new
            step = TutorialStep(rawValue: new)
            
            switch step {
            case .onboarding:
                isOnboardingViewVisible = true
            case .canvasTutorialSheet:
                isOnboardingViewVisible = false
                isCanvasTutorialSheetVisible = true
            case .drawLoop:
                isCanvasTutorialSheetVisible = false
                bannerHint = .drawLoop
            case .tapARButton:
                bannerHint = .tapARButton
            case .ARTutorialSheet:
                bannerHint = nil
                isARTutorialSheetVisible = true
            case .tapSurface:
                isARTutorialSheetVisible = false
                bannerHint = .tapSurface
            case .slideUpLever:
                bannerHint = .slideUpLever
            case .dismissARView:
                bannerHint = .closeAR
            case .endTutorialSheet:
                bannerHint = nil
                isEndTutorialSheetVisible = true
            default:
                endTutorial()
            }
        }
    }
    
    private func hintSleepDuration(for step: TutorialStep) -> Double {
        switch step {
        case .drawLoop:
            2.5
        case .tapSurface:
            3.5
        case .slideUpLever:
            7.5
        default:
            0
        }
    }
}

enum TutorialStep: Int, Codable, Equatable {
    case onboarding = 1
    case canvasTutorialSheet = 2
    case drawLoop = 3
    case tapARButton = 4
    case ARTutorialSheet = 5
    case tapSurface = 6
    case slideUpLever = 7
    case dismissARView = 8
    case endTutorialSheet = 9
}
