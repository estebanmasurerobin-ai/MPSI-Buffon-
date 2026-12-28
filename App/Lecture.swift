import Foundation
import Vision
import ImageIO
import CoreGraphics

/// Lecture du texte d'une photo sur l'appareil (Vision d'Apple) : sans réseau, sans compte, sans clé.
/// Rend les lignes avec leur place dans la photo ; la page les range en mots, citations ou erreurs (voir « Scanner » dans index.html).
enum Lecture {
    /// Photo remise à l'endroit et ramenée à une taille raisonnable (JPEG, HEIC, PNG…).
    static func image(_ d: Data, cote: Int = 3600) -> CGImage? {
        guard let s = CGImageSourceCreateWithData(d as CFData, nil) else { return nil }
        let o: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                  kCGImageSourceCreateThumbnailWithTransform: true,
                                  kCGImageSourceThumbnailMaxPixelSize: cote]
        return CGImageSourceCreateThumbnailAtIndex(s, 0, o as CFDictionary)
    }

    /// `langues` : codes par ordre de préférence (« en », « fr »…). Ceux que l'appareil ne sait pas lire sont ignorés.
    /// Points en pixels, origine en haut à gauche : a = milieu du bord gauche de la ligne, b = milieu du bord droit.
    static func lire(_ d: Data, langues: [String]) -> [String: Any]? {
        guard let img = image(d) else { return nil }
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.usesLanguageCorrection = true
        let connues = (try? r.supportedRecognitionLanguages()) ?? []
        let choisies = langues.compactMap { c in connues.first { $0 == c || $0.hasPrefix(c + "-") } }
        if !choisies.isEmpty { r.recognitionLanguages = choisies }
        do { try VNImageRequestHandler(cgImage: img, options: [:]).perform([r]) } catch { return nil }
        let l = Double(img.width), h = Double(img.height)
        let lignes: [[String: Any]] = (r.results ?? []).compactMap { o in
            guard let t = o.topCandidates(1).first else { return nil }
            func milieu(_ p: CGPoint, _ q: CGPoint) -> [Double] { [Double(p.x + q.x) / 2 * l, (1 - Double(p.y + q.y) / 2) * h] }
            let haut = hypot(Double(o.topLeft.x - o.bottomLeft.x) * l, Double(o.topLeft.y - o.bottomLeft.y) * h)
            return ["t": t.string, "a": milieu(o.topLeft, o.bottomLeft), "b": milieu(o.topRight, o.bottomRight), "h": haut]
        }
        return ["l": l, "h": h, "lignes": lignes]
    }
}
