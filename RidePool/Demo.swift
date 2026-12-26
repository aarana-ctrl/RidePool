// Demo.swift – RidePool
// Local testing only. The "RidePool Demo" scheme passes -useEmulator, which swaps
// the live project for the demo running on the Mac (web/dev/start.mjs).

#if DEBUG
import Foundation
import FirebaseAuth
import FirebaseFirestore

enum Demo {
    static let isOn = ProcessInfo.processInfo.arguments.contains("-useEmulator")

    // The simulator shares the Mac's own localhost. An iPhone reaches the Mac over
    // its cable, by the name the build saved, on the ports start.mjs passes along.
    #if targetEnvironment(simulator)
    private static let host = "localhost"
    private static let ports = (site: 5173, auth: 9099, store: 8085)
    #else
    private static let host = Bundle.main.url(forResource: "DemoHost", withExtension: "txt")
        .flatMap { try? String(contentsOf: $0, encoding: .utf8) }?
        .trimmingCharacters(in: .whitespacesAndNewlines) ?? "localhost"
    private static let ports = (site: 5174, auth: 9199, store: 8185)
    #endif

    static let accountsURL = URL(string: "http://\(host):\(ports.site)/dev/accounts.json")

    static func connect() {
        Auth.auth().useEmulator(withHost: host, port: ports.auth)
        try? Auth.auth().signOut()   // the test accounts are recreated with each demo
        let settings = Firestore.firestore().settings
        settings.host = "\(host):\(ports.store)"
        settings.isSSLEnabled = false
        settings.cacheSettings = MemoryCacheSettings()
        Firestore.firestore().settings = settings
    }
}
#endif
