import SwiftUI

// Central theme colors — change here and it affects every view
extension Color {
    /// Primary brand green (light mode)
    static let brand = Color(red: 0.188, green: 0.690, blue: 0.235)
    /// Softer variant for backgrounds
    static let brandSubtle = Color(red: 0.188, green: 0.690, blue: 0.235).opacity(0.10)
    /// Dark variant for toolbar
    static let brandDark  = Color(red: 0.12,  green: 0.48,  blue: 0.16)
}
