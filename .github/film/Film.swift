import XCTest
final class Film: XCTestCase {
    var app: XCUIApplication!
    func photo(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    func va(_ r: String) { app.open(URL(string: "prepa://" + r)!); sleep(4) }
    func tourner(_ o: UIDeviceOrientation) { XCUIDevice.shared.orientation = o; sleep(4) }
    func testSuivante() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication(); app.launch(); sleep(20)
        let w = app.webViews.firstMatch
        photo("1-accueil"); w.swipeUp(velocity: .slow); sleep(2); photo("2-accueil-defile"); w.swipeUp(velocity: .slow); sleep(2); photo("3-accueil-bas")
        va("edt"); photo("4-edt-debout"); w.swipeUp(velocity: .slow); sleep(2); photo("5-edt-defile")
        tourner(.landscapeLeft); va("edt"); photo("6-edt-couche")
        va("accueil"); photo("7-accueil-couche"); va("matieres"); photo("8-matieres-couche"); va("s-maths"); photo("9-maths-couche")
        va("scan"); photo("a-scanner-couche"); tourner(.portrait); photo("b-scanner-debout"); va("accueil"); photo("c-accueil-debout")
    }
}
