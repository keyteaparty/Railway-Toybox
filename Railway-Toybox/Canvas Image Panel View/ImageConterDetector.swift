//
//  File.swift
//  Railway Box
//
//  Created by 相馬けいとぅ on 2026/02/10.
//

import Vision
import UIKit

struct ImageContourDetector {
    
    static func perform(for image: UIImage) async throws -> (contourPath: [VNContour], maskedImage: UIImage)? {
        guard let cgImage = image.cgImage else { return nil }
        
        let maskRequest = VNGenerateForegroundInstanceMaskRequest()
        maskRequest.revision = VNGenerateForegroundInstanceMaskRequestRevision1
        
        let requestHandler = VNImageRequestHandler(cgImage: cgImage, orientation: image.cgImageOrientation, options: [:])
        try requestHandler.perform([maskRequest])
        
        guard let observation = maskRequest.results?.first as? VNInstanceMaskObservation else { return nil }
        
        let instances = observation.allInstances
        guard !instances.isEmpty else { return nil }
        
        let scaledMask = try observation.generateScaledMaskForImage(forInstances: instances, from: requestHandler)
        let cutoutBuffer = try observation.generateMaskedImage(ofInstances: instances, from: requestHandler, croppedToInstancesExtent: false)
        
        guard
            //let scaled = UIImage(pixelBuffer: scaledMask, orientation: image.cgImageOrientation),
            let image = UIImage(pixelBuffer: cutoutBuffer, orientation: image.cgImageOrientation),
            let contours = Self.detectContour(fromMask: scaledMask, orientation: image.cgImageOrientation)
        else {
            return nil
        }
        
        return (contours, image)
    }
    
    private static func detectContour(fromMask maskBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation) -> [VNContour]? {
        let contourRequest = VNDetectContoursRequest()
        contourRequest.revision = VNDetectContourRequestRevision1
        contourRequest.contrastAdjustment = 1.0
        contourRequest.detectsDarkOnLight = false
        contourRequest.maximumImageDimension = 1024
        
        let requestHandler = VNImageRequestHandler(cvPixelBuffer: maskBuffer, orientation: orientation, options: [:])
        do {
            try requestHandler.perform([contourRequest])
            guard let obs = contourRequest.results?.first as? VNContoursObservation else { return nil }
            return obs.topLevelContours
        } catch {
            //print(error.localizedDescription)
        }
        return nil
    }
}
