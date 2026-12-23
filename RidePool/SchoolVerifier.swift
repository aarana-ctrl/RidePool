// SchoolVerifier.swift – RidePool
// Multi-tier verification that an email belongs to a real school.
//
// Tier 1 — Standard patterns  : .edu, .k12.*, international school TLDs
// Tier 2 — Curated domain list: known US school district / charter domains
// Tier 3 — Heuristic analysis : common isd/usd/cusd sub-strings
// Tier 4 — (Planned)          : Cloud Function → NCES / Clearbit API
//
// Keep in sync with isSchoolUser() in web/firestore.rules, which enforces this
// on the server, and isSchoolEmail() in web/app.js.

import Foundation

actor SchoolVerifier {

    static let shared = SchoolVerifier()
    private init() {}

    enum VerificationResult: Equatable {
        case approved(tier: Int, reason: String)
        case denied
    }

    // MARK: - Curated Domain List
    // Keep alphabetical within each region block for easy diffing.

    private let knownDomains: Set<String> = [
        // ── Washington State ─────────────────────────────────────────────
        "auburn.wednet.edu",       // Auburn SD
        "bsd405.org",              // Bellevue SD
        "edmonds.wednet.edu",      // Edmonds SD
        "everettsd.org",           // Everett SD
        "fwps.org",                // Federal Way PS
        "issaquah.wednet.edu",     // Issaquah SD
        "kent.k12.wa.us",          // Kent SD
        "lwsd.org",                // Lake Washington SD (e.g. @lwsd.org)
        "mercerisland.wednet.edu", // Mercer Island SD
        "mukilteo.wednet.edu",     // Mukilteo SD
        "nsd.org",                 // Northshore SD
        "psd401.net",              // Puyallup SD
        "renton.wednet.edu",       // Renton SD
        "rentonschools.us",        // Renton SD alt
        "riverview.wednet.edu",    // Riverview SD
        "seattleschools.org",      // Seattle PS
        "shorelineschools.org",    // Shoreline SD
        "tahoma.wednet.edu",       // Tahoma SD

        // ── California ───────────────────────────────────────────────────
        "berkeley.net",            // Berkeley USD
        "berkeleyschools.net",
        "fremont.k12.ca.us",
        "lausd.net",               // LA USD
        "ousd.org",                // Oakland USD
        "pusd.us",                 // Pasadena USD
        "sandi.net",               // San Diego USD
        "scusd.edu",               // Sacramento City USD
        "sfusd.edu",               // San Francisco USD

        // ── New York ─────────────────────────────────────────────────────
        "buffalo.k12.ny.us",
        "schools.nyc.gov",         // NYC DOE

        // ── Texas ────────────────────────────────────────────────────────
        "aldine.k12.tx.us",
        "austinisd.org",
        "dallasisd.org",
        "fortbendisd.com",
        "houstonisd.org",
        "northsisd.net",

        // ── Illinois ─────────────────────────────────────────────────────
        "cps.edu",                 // Chicago PS
        "d211.org",
        "d214.org",

        // ── Florida ──────────────────────────────────────────────────────
        "browardschools.com",
        "dadeschools.net",
        "duvalschools.org",
        "ocps.net",
        "pcsb.org",

        // ── Other Major Districts ─────────────────────────────────────────
        "bostonpublicschools.org",
        "clevelandmetroschools.org",
        "cmsd.k12.oh.us",
        "fcps.edu",                // Fairfax County PS
        "gcps.k12.ga.us",
        "mcpsmd.org",              // Montgomery County PS
        "pgcps.org",
        "philasd.org",
    ]

    // MARK: - Verify

    func verify(email: String) async -> VerificationResult {
        guard let domain = email.lowercased()
                .components(separatedBy: "@").last,
              !domain.isEmpty, domain.contains(".")
        else { return .denied }

        // ── Tier 1a : .edu ───────────────────────────────────────────────
        if domain.hasSuffix(".edu") {
            return .approved(tier: 1, reason: ".edu domain")
        }

        // ── Tier 1b : .k12. patterns ─────────────────────────────────────
        if domain.range(of: #"\.k12\.[a-z]{2}\.us$"#, options: .regularExpression) != nil {
            return .approved(tier: 1, reason: ".k12 domain")
        }

        // ── Tier 1c : International school TLDs ──────────────────────────
        let intlTLDs = [".sch.uk", ".ac.uk", ".edu.au", ".school.nz",
                        ".edu.sg", ".ac.nz", ".edu.in", ".edu.ph",
                        ".edu.my", ".edu.hk", ".edu.cn"]
        if intlTLDs.contains(where: { domain.hasSuffix($0) }) {
            return .approved(tier: 1, reason: "international school TLD")
        }

        // ── Tier 2 : Curated domain list ─────────────────────────────────
        if knownDomains.contains(domain) {
            return .approved(tier: 2, reason: "known district domain")
        }

        // ── Tier 3a : Common US school sub-string patterns ───────────────
        let heuristicSuffixes = [".schools.us", ".school.us", ".isd.us",
                                 ".csd.us", ".usd.us", ".sch.us"]
        if heuristicSuffixes.contains(where: { domain.hasSuffix($0) }) {
            return .approved(tier: 3, reason: "school domain pattern")
        }

        // ── Tier 3b : Known school-district sub-strings in domain label ───
        let schoolLabels = ["isd", "usd", "cusd", "pusd", "musd", "busd",
                            "nusd", "rusd", "tusd", "fcps", "dcps", "mcps",
                            "lausd", "sfusd", "cps", "nycdoe", "schools",
                            "schooldistrict", "academy", "charter"]
        let labels = domain.components(separatedBy: ".")
        if labels.dropLast().contains(where: { schoolLabels.contains($0) }) {
            return .approved(tier: 3, reason: "heuristic school label")
        }

        // ── Tier 4 : (Planned) Cloud Function → NCES / external API ──────
        // When deployed, a Firebase Cloud Function can call the NCES API
        // (https://nces.ed.gov/ccd/schoolsearch/) or similar to confirm
        // whether a domain is registered to an educational institution.
        // Until that is wired up, unknown domains fall through to .denied.

        return .denied
    }
}
