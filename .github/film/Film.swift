import XCTest
final class Film: XCTestCase {
    func photo(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    var app: XCUIApplication!
    func e(_ n: String) -> XCUIElement { app.webViews.firstMatch.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR title == %@", n, n)).firstMatch }
    func pt(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { app.windows.firstMatch.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
    func c(_ n: String) -> XCUICoordinate { let f = e(n).frame; return pt(f.midX, f.midY) }
    func testFilm() throws {
        continueAfterFailure = true
        app = XCUIApplication(); app.launch(); sleep(12)
        app.open(URL(string: "prepa://scan")!); sleep(4); photo("1-scan")
        app.webViews.firstMatch.swipeUp(velocity: .slow); sleep(2); photo("2-scan-defile")
        app.open(URL(string: "prepa://s-maths")!); sleep(4); photo("3-maths")
        let f = e("Chapitres").frame; print("SEG", f)
        let y = f.midY, w = f.width
        pt(f.midX, y).press(forDuration: 0.4, thenDragTo: pt(f.midX + 1.5 * w, y), withVelocity: 60, thenHoldForDuration: 1.5); sleep(2); photo("4-maths-glisse")
        app.open(URL(string: "prepa://accueil")!); sleep(3); photo("5-accueil")
    }
    func testIPad() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .landscapeLeft
        app = XCUIApplication(); app.launch(); sleep(15)
        app.open(URL(string: "prepa://s-chimie")!); sleep(4); photo("a-chimie")
        // la barre de côté défile, la barre en verre ne bouge pas
        pt(120, 600).press(forDuration: 0.05, thenDragTo: pt(120, 200)); sleep(2); photo("b-menu-defile")
        app.open(URL(string: "prepa://reglages")!); sleep(3)
        pt(120, 200).press(forDuration: 0.05, thenDragTo: pt(120, 600)); sleep(1)
        pt(120, 600).press(forDuration: 0.05, thenDragTo: pt(120, 200)); sleep(2); photo("c-reglages-menu-defile")
        c("Masquer ou afficher la barre latérale").tap(); sleep(3); photo("d-menu-ferme")
        app.open(URL(string: "prepa://s-maths")!); sleep(3); photo("e-maths-menu-ferme")
        app.webViews.firstMatch.swipeUp(velocity: .slow); sleep(2); photo("f-maths-defile")
        let L = app.windows.firstMatch.frame.width, y: CGFloat = 50, x0 = L / 2 - 140, x1 = L / 2 + 140
        pt(L / 2, y).tap(); sleep(3); photo("g-matieres")
        pt(x0, y).tap(); sleep(3); photo("h-accueil")
        pt(x0, y).press(forDuration: 0.3, thenDragTo: pt(x0 + 70, y), withVelocity: 60, thenHoldForDuration: 1.0); sleep(2)
        pt(x1, y).tap(); sleep(3); photo("i-scanner")
        pt(L / 2 + 235, y).tap(); sleep(3); photo("j-loupe")
        pt(L / 2 - 235, y).tap(); sleep(3); photo("k-menu-rouvert")
        XCUIDevice.shared.orientation = .portrait; sleep(3); photo("l-portrait")
    }
}
