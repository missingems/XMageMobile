import SwiftUI

enum Theme {
    static let ink = Color(red: 0.086, green: 0.125, blue: 0.165)
    static let night = Color(red: 0.118, green: 0.204, blue: 0.251)
    static let slate = Color(red: 0.208, green: 0.322, blue: 0.353)
    static let slateLight = Color(red: 0.314, green: 0.459, blue: 0.494)
    static let walnut = Color(red: 0.420, green: 0.259, blue: 0.149)
    static let walnutLight = Color(red: 0.580, green: 0.384, blue: 0.227)
    static let walnutDark = Color(red: 0.235, green: 0.141, blue: 0.082)
    static let brass = Color(red: 0.788, green: 0.604, blue: 0.271)
    static let brassLight = Color(red: 1.0, green: 0.890, blue: 0.631)
    static let brassDark = Color(red: 0.478, green: 0.325, blue: 0.125)
    static let parchment = Color(red: 0.957, green: 0.902, blue: 0.776)
    static let parchmentDark = Color(red: 0.851, green: 0.761, blue: 0.584)
    static let ember = Color(red: 1.0, green: 0.478, blue: 0.184)
    static let mint = Color(red: 0.361, green: 1.0, blue: 0.788)
    static let rose = Color(red: 1.0, green: 0.302, blue: 0.369)
    static let azure = Color(red: 0.361, green: 0.722, blue: 1.0)
    static let crimson = Color(red: 0.659, green: 0.196, blue: 0.235)

    static let brassRim = LinearGradient(colors: [brassLight, brass, brassDark, brass], startPoint: .topLeading, endPoint: .bottomTrailing)
}
