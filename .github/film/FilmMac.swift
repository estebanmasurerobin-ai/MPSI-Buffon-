import XCTest
final class FilmMac: XCTestCase {
    func photo(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    func rafale(_ n: String) {
        DispatchQueue.global().async {
            for i in 0..<14 { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: NSTemporaryDirectory() + "rafale-\(n)-\(String(format: "%02d", i)).png")); usleep(150_000) }
        }
    }
    func testFilm() throws {
        continueAfterFailure = true
        let app = XCUIApplication(); app.launch(); sleep(12); photo("m1-menu-ouvert")
        let w = app.windows.firstMatch
        app.typeKey("\\", modifierFlags: .command); sleep(3); photo("m2-menu-ferme")
        let W = w.frame.width, y: CGFloat = 26
        func p(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { w.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
        print("SEG depart", w.frame)
        p(W / 2, y).click(); sleep(3); photo("m3-matieres")
        p(W / 2 + 112, y).click(); sleep(3); photo("m4-scanner")
        p(W / 2 - 112, y).click(); sleep(3); photo("m5-accueil")
        rafale("a")
        p(W / 2 - 112, y).click(forDuration: 0.6, thenDragTo: p(W / 2 + 112, y), withVelocity: 150, thenHoldForDuration: 0.6); sleep(3); photo("m6-glisse-scanner")
        print("SEG apres glisse sur la barre (doit etre pareil)", w.frame)
        p(W / 2 + 192, y).click(); sleep(2); photo("m7-loupe")
        app.typeKey(.escape, modifierFlags: [])
        p(W / 2 - 113, y - 16).click(); sleep(3); photo("m8-bord-haut-accueil")
        w.scroll(byDeltaX: 0, deltaY: -160); sleep(1); photo("m9-defile"); w.scroll(byDeltaX: 0, deltaY: 300); sleep(1)
        p(W / 2 - 192, y).click(); sleep(3); photo("ma-menu-rouvert")
        app.typeKey("\\", modifierFlags: .command); sleep(2)
        p(W - 40, w.frame.height - 0.5).click(forDuration: 0.3, thenDragTo: p(W - 40, w.frame.height - 80)); sleep(2)
        print("SEG apres taille", w.frame); photo("mb-taille")
        for (i, h) in [CGFloat(8), 26, 44].enumerated() {
            p(200, h).click(forDuration: 0.4, thenDragTo: p(240, h + 30), withVelocity: 120, thenHoldForDuration: 0.3); sleep(1)
            print("SEG", i, "glisse hors barre, hauteur", h, "(doit bouger)", w.frame)
        }
        photo("mc-deplacee")
        // cartes en plein écran : le bouton du haut (36 à 80) doit répondre sur toute sa hauteur
        func e(_ n: String) -> XCUIElement { w.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR title == %@", n, n)).firstMatch }
        app.open(URL(string: "prepa://c-m01")!); sleep(4)
        e("Cartes").click(); sleep(3); print("SEG plein", e("Plein écran").frame); e("Plein écran").click(); sleep(3); photo("md-cartes-plein")
        let q = e("Quitter le plein écran").frame; print("SEG quitter", q, w.frame)
        w.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: q.midX - w.frame.minX, dy: 40)).click(); sleep(3)
        print("SEG quitte avec un clic en haut du bouton (doit etre false)", e("Quitter le plein écran").exists); photo("me-cartes-quitte")
    }
}
