// Environnement du build — docs/13-SPEC-SDK.md §13. Un build de développement, de simulateur,
// TestFlight ou de recette ne doit pas compter dans les chiffres : le serveur ne compte que `production`.
import Foundation

enum BuildEnvironment {
    /// Clé de l'Info.plist de l'app (niveau 2), alimentée par un réglage xcconfig par configuration.
    static let infoPlistKey = "StaminaEnvironment"

    static let aliases = ["prod": "production", "dev": "debug", "development": "debug"]

    enum Normalized: Equatable {
        case value(String)
        /// Vide ou variable de build non résolue (`$(…)`, `${…}`) : rien n'est réglé, ignoré sans warn.
        case unset
        /// Hors format : ignoré avec un warn.
        case invalid
    }

    /// Espaces retirés, minuscules, alias ; jeton `^[a-z0-9_-]{1,32}$` sinon invalide.
    static func normalize(_ raw: String) -> Normalized {
        let token = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if token.isEmpty || token.contains("$(") || token.contains("${") { return .unset }
        let allowed = token.unicodeScalars.allSatisfy { s in
            (s.value >= 97 && s.value <= 122) || (s.value >= 48 && s.value <= 57) || s == "_" || s == "-"
        }
        guard allowed, token.unicodeScalars.count <= 32 else { return .invalid }
        return .value(aliases[token] ?? token)
    }

    /// Résolution pure, par priorité décroissante : `explicit` (configure), `build` (Info.plist),
    /// `detected` (détection automatique). Une valeur absente, vide ou non résolue est ignorée en
    /// silence, une valeur hors format avec un warn ; un `production` déclaré est ignoré (warn, puis
    /// niveau suivant) quand la détection dit `debug` ou `simulator`.
    static func resolve(
        explicit: String?,
        build: String?,
        detected: String?,
        warn: (String) -> Void = { Log.warn($0) }
    ) -> String? {
        let detectedIsDev = detected == "debug" || detected == "simulator"
        let levels: [(source: String, raw: String?)] = [
            ("configure(environment:)", explicit),
            ("Info.plist \(infoPlistKey)", build),
        ]
        for (source, raw) in levels {
            guard let raw else { continue }
            switch normalize(raw) {
            case .unset:
                continue // cas normal d'une configuration Release qui ne règle rien
            case .invalid:
                warn("environment: \"\(raw)\" (\(source)) ignoré — hors format [a-z0-9_-]{1,32}.")
            case .value(let value):
                if value == "production", detectedIsDev {
                    warn("environment: \"production\" (\(source)) ignoré — ce build est détecté \(detected ?? "").")
                    continue
                }
                return value
            }
        }
        return detected
    }
}
