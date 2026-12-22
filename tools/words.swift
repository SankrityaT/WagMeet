// Prints the words in each picture, so an empty or wrong one is obvious without opening it.
// usage: swift tools/words.swift picture.png...
import Foundation
import ImageIO
import Vision

for path in CommandLine.arguments.dropFirst() {
    let url = URL(fileURLWithPath: path)
    let name = url.deletingLastPathComponent().lastPathComponent + "/" + url.deletingPathExtension().lastPathComponent
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let picture = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        print("\(name): can't be opened")
        continue
    }
    // The careful way needs a chip that rented Macs don't always lend out.
    for level in [VNRequestTextRecognitionLevel.accurate, .fast] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = level
        guard (try? VNImageRequestHandler(cgImage: picture).perform([request])) != nil, let found = request.results, !found.isEmpty else { continue }
        print("\(name): " + found.compactMap { $0.topCandidates(1).first?.string }.joined(separator: " | "))
        break
    }
}
