import XCTest
final class FilmMac: XCTestCase {
    func photo(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    // Photos pendant le glissé (le test attend la fin du geste, d'où l'autre fil)
    func rafale(_ n: String) {
        DispatchQueue.global().async {
            for i in 0..<14 { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: NSTemporaryDirectory() + "rafale-\(n)-\(String(format: "%02d", i)).png")); usleep(150_000) }
        }
    }
    func testFilm() throws {
        continueAfterFailure = true
        let app = XCUIApplication(); app.launch(); sleep(12); photo("m1-accueil")
        let w = app.windows.firstMatch
        app.typeKey(",", modifierFlags: .command); sleep(4); photo("m2-reglages")
        func e(_ n: String) -> XCUIElement { w.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR title == %@ OR value == %@", n, n, n)).firstMatch }
        func c(_ n: String) -> XCUICoordinate { e(n).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)) }
        print("SEG REDUIT", NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency); print("SEG", e("Normale").frame, e("Grande").frame, w.frame)
        if e("Grande").exists {
            print("SEG TMP", NSTemporaryDirectory()); rafale("a")
            c("Normale").click(forDuration: 0.8, thenDragTo: c("Grande"), withVelocity: 150, thenHoldForDuration: 0.8); sleep(2); photo("m3-grande")
            c("Normale").click(); sleep(2)
        }
        e("Maths").click(); sleep(3); photo("m4-maths")
        print("SEG", e("Chapitres").exists, e("Jury").frame)
        if e("Jury").exists {
            rafale("b")
            c("Chapitres").click(forDuration: 0.8, thenDragTo: c("Jury"), withVelocity: 180, thenHoldForDuration: 0.8); sleep(2); photo("m5-jury")
            c("Chapitres").click(); sleep(2)
        }
        app.typeKey("\\", modifierFlags: .command); sleep(3); photo("m8-menu-ferme")
        let W = w.frame.width
        func p(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { w.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
        p(W / 2 - 140, 58).click(); sleep(3); photo("m9-haut-accueil")
        p(W / 2 + 140, 58).click(); sleep(3); photo("ma-haut-scanner")
        p(W / 2, 58).click(); sleep(3); photo("mb-haut-matieres")
        p(W / 2 + 235, 58).click(); sleep(2); photo("mc-loupe")
        p(W / 2 - 235, 58).click(); sleep(3); photo("md-menu-rouvert")
        w.scroll(byDeltaX: 0, deltaY: -120); sleep(1); photo("m6-defile"); w.scroll(byDeltaX: 0, deltaY: 200); sleep(1); photo("m7-remonte")
    }
}
