import SwiftUI

enum Theme {
    static let ink = Color(red: 0.047, green: 0.075, blue: 0.122)
    static let night = Color(red: 0.078, green: 0.129, blue: 0.208)
    static let slate = Color(red: 0.153, green: 0.231, blue: 0.349)
    static let slateLight = Color(red: 0.231, green: 0.329, blue: 0.471)
    static let panel = Color(red: 0.106, green: 0.169, blue: 0.267)
    static let panelLight = Color(red: 0.169, green: 0.251, blue: 0.376)
    static let panelDark = Color(red: 0.063, green: 0.102, blue: 0.169)
    static let line = Color(red: 0.345, green: 0.451, blue: 0.604)
    static let lineDark = Color(red: 0.227, green: 0.318, blue: 0.455)
    static let gold = Color(red: 1.0, green: 0.851, blue: 0.541)
    static let paper = Color(red: 0.925, green: 0.945, blue: 0.973)
    static let paperDark = Color(red: 0.780, green: 0.824, blue: 0.886)
    static let accent = Color(red: 0.941, green: 0.651, blue: 0.235)
    static let mint = Color(red: 0.361, green: 1.0, blue: 0.788)
    static let rose = Color(red: 1.0, green: 0.302, blue: 0.369)
    static let azure = Color(red: 0.361, green: 0.722, blue: 1.0)
    static let crimson = Color(red: 0.659, green: 0.196, blue: 0.235)

    static let edge = line.opacity(0.55)
}
