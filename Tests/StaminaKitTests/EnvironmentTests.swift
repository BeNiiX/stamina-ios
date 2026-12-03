// Résolution de l'environnement du build (docs/13-SPEC-SDK.md §13) — fonction pure, sans Bundle.
import XCTest
@testable import StaminaKit

final class EnvironmentTests: XCTestCase {
    private func resolve(_ explicit: String?, _ build: String?, _ detected: String?) -> (value: String?, warnings: [String]) {
        var warnings: [String] = []
        let value = BuildEnvironment.resolve(explicit: explicit, build: build, detected: detected) { warnings.append($0) }
        return (value, warnings)
    }

    func testNormalize() {
        XCTAssertEqual(BuildEnvironment.normalize(" Staging "), .value("staging"))
        XCTAssertEqual(BuildEnvironment.normalize("QA_2-eu\n"), .value("qa_2-eu"))
        XCTAssertEqual(BuildEnvironment.normalize("prod"), .value("production"))
        XCTAssertEqual(BuildEnvironment.normalize("PROD"), .value("production"))
        XCTAssertEqual(BuildEnvironment.normalize("dev"), .value("debug"))
        XCTAssertEqual(BuildEnvironment.normalize("Development"), .value("debug"))
        XCTAssertEqual(BuildEnvironment.normalize(String(repeating: "a", count: 32)), .value(String(repeating: "a", count: 32)))
        for invalid in ["pré prod!", "pre prod", "préprod", "a.b", String(repeating: "a", count: 33)] {
            XCTAssertEqual(BuildEnvironment.normalize(invalid), .invalid, "\"\(invalid)\" hors format")
        }
        for unset in ["", "   ", "$(STAMINA_ENVIRONMENT)", "${APP_ENV}", " $(STAMINA_ENVIRONMENT) "] {
            XCTAssertEqual(BuildEnvironment.normalize(unset), .unset, "\"\(unset)\" non réglé")
        }
    }

    func testPriority() {
        XCTAssertEqual(resolve("staging", "qa", "testflight").value, "staging", "explicite d'abord")
        XCTAssertEqual(resolve(nil, "qa", "testflight").value, "qa", "puis le réglage de build")
        XCTAssertEqual(resolve(nil, nil, "testflight").value, "testflight", "puis la détection")
        XCTAssertNil(resolve(nil, nil, nil).value)
        XCTAssertEqual(resolve(nil, nil, "production").warnings, [], "aucun warn sans valeur déclarée")
    }

    func testInvalidFallsThroughWithWarning() {
        let explicit = resolve("pré prod!", "qa", "production")
        XCTAssertEqual(explicit.value, "qa", "explicite invalide → réglage de build")
        XCTAssertEqual(explicit.warnings.count, 1)
        XCTAssertTrue(explicit.warnings[0].contains("pré prod!"))

        let both = resolve("a.b", "pré prod!", "testflight")
        XCTAssertEqual(both.value, "testflight", "tout hors format → détection")
        XCTAssertEqual(both.warnings.count, 2)
    }

    func testUnsetFallsThroughSilently() {
        let both = resolve("", "$(STAMINA_ENVIRONMENT)", "testflight")
        XCTAssertEqual(both.value, "testflight", "rien de réglé → détection")
        XCTAssertEqual(both.warnings, [], "vide et variable non résolue : sans warn")
        let braces = resolve("${APP_ENV}", "  ", "debug")
        XCTAssertEqual(braces.value, "debug")
        XCTAssertEqual(braces.warnings, [])
        XCTAssertEqual(resolve("", "staging", "production").value, "staging", "explicite vide → réglage de build")
    }

    func testProductionGuard() {
        for dev in ["debug", "simulator"] {
            let explicit = resolve("production", nil, dev)
            XCTAssertEqual(explicit.value, dev, "production explicite refusé sur \(dev)")
            XCTAssertEqual(explicit.warnings.count, 1)
            XCTAssertEqual(resolve(nil, "prod", dev).value, dev, "production de build refusé sur \(dev)")
            let next = resolve("prod", "staging", dev)
            XCTAssertEqual(next.value, "staging", "production ignoré → niveau suivant")
            XCTAssertEqual(next.warnings.count, 1)
            XCTAssertEqual(resolve("production", "production", dev).warnings.count, 2, "un warn par niveau refusé")
            XCTAssertEqual(resolve("staging", nil, dev).value, "staging", "une valeur de test reste permise")
        }
        XCTAssertEqual(resolve("production", nil, "testflight").value, "production", "pas de garde-fou hors debug/simulator")
        XCTAssertEqual(resolve(nil, "production", "production").value, "production")
        XCTAssertEqual(resolve("production", nil, nil).value, "production")
    }

    func testTestValuesAllowedOnProductionBuild() {
        XCTAssertEqual(resolve("staging", nil, "production").value, "staging")
        XCTAssertEqual(resolve(nil, "internal", "production").value, "internal")
        XCTAssertEqual(resolve("dev", nil, "production").value, "debug")
    }
}
