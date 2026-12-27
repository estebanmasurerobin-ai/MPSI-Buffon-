// Source de App/Lentille.metallib (compilé par le workflow « Lentille », pour ne rien demander à Xcode)
#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Sous-bulle de la bulle Liquid Glass : une lentille de la même forme que la bulle, sans couleur ni contour
// (on ne la voit donc pas) ; seul son effet se voit. Le centre reste net ; près du bord, icônes et lettres
// sont étirées vers la paroi, tout autour de la bulle, sans séparer les couleurs (Estéban : flou en haut de la bulle).
//
// b     : pour chaque bulle, [x, y, largeur, hauteur, force 0…1] dans le repère de la vue ; count = nombre de flottants.
// Hors des bulles : rien n'est changé (la vue est ensuite découpée à la forme de la bulle).
[[ stitchable ]] half4 bulle(float2 p, SwiftUI::Layer layer, device const float *b, int count) {
    for (int i = 0; i + 4 < count; i += 5) {
        float2 half_ = float2(b[i + 2], b[i + 3]) * 0.5;
        float k = b[i + 4];
        if (k < 0.01 || half_.x < 4 || half_.y < 4) continue;
        float2 q = p - (float2(b[i], b[i + 1]) + half_);
        float r = min(half_.x, half_.y);
        // distance au bord de la pilule (négative dedans) et direction vers ce bord
        float2 e = abs(q) - (half_ - r);
        float2 o = max(e, 0.0);
        float len = length(o);
        float d = len + min(max(e.x, e.y), 0.0) - r;
        if (d >= 0) continue;
        float2 n = len > 1e-3 ? o / len : (e.x > e.y ? float2(1, 0) : float2(0, 1));
        n *= float2(q.x < 0 ? -1 : 1, q.y < 0 ? -1 : 1);
        // force : nulle au centre, de plus en plus vive vers la paroi (profil d'un bord de verre arrondi)
        // plus large en haut et en bas, pour que logos et lettres s'y étirent aussi ; douce sur les côtés, où elle dédoublait les logos
        float haut = n.y * n.y;
        float band = mix(min(14.0, half_.y * 0.4), half_.y * 0.8, haut);
        float t = clamp(1.0 + d / band, 0.0, 1.0);
        if (t <= 0) return layer.sample(p);
        float s = band * mix(0.55, 0.5, haut) * k * (1.0 - sqrt(max(0.0, 1.0 - t * t)));
        return layer.sample(p - n * s);
    }
    return layer.sample(p);
}
