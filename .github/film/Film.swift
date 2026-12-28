import XCTest
final class Film: XCTestCase {
    func photo(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    var app: XCUIApplication!
    func e(_ n: String) -> XCUIElement { app.webViews.firstMatch.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR title == %@", n, n)).firstMatch }
    func pt(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { app.windows.firstMatch.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
    func testIPad() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .landscapeLeft
        app = XCUIApplication(); app.launch(); sleep(15)
        let f = e("Masquer ou afficher la barre latérale").frame; print("SEG menu", f); pt(f.midX, f.midY).tap(); sleep(3); photo("a-accueil")
        let L = app.windows.firstMatch.frame.width, y: CGFloat = 55
        pt(L / 2 - 6, y).tap(); sleep(3); photo("b-matieres")
        app.open(URL(string: "prepa://s-maths")!); sleep(3); photo("c-maths")
        app.webViews.firstMatch.swipeUp(velocity: .slow); sleep(2); photo("d-maths-defile")
        pt(L / 2 - 112, y).press(forDuration: 0.3, thenDragTo: pt(L / 2 + 103, y), withVelocity: 60, thenHoldForDuration: 1.0); sleep(3); photo("e-scanner")
        pt(L / 2 + 187, y).tap(); sleep(3); photo("f-loupe")
        XCUIDevice.shared.orientation = .portrait; sleep(3); photo("g-portrait")
    }
}
