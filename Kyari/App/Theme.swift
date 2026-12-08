// Theme.swift
// Colours and the heading font from the Figma UI page (file RdQXQvjdKrBxHoj7N0pNI7).
// Keeping them here means a colour change in Figma is a one-line change in the app.
import SwiftUI
import CoreText
import UIKit

extension Color {
    /// Lets us write colours the way Figma shows them, e.g. Color(hex: 0x0B6B35).
    /// The bit shifts pull the red, green and blue bytes out of the number.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    // Figma colour tokens. The `k` prefix keeps them apart from SwiftUI's own colour names.
    static let kBackground = Color(hex: 0xFAF8F3)   // warm off-white page
    static let kInk = Color(hex: 0x1F1F1F)          // main text
    static let kSubtle = Color(hex: 0x5C5A55)       // secondary text
    static let kHairline = Color(hex: 0xECE7DD)     // thin borders and dividers
    static let kGreen = Color(hex: 0x0B6B35)        // buttons, selected tab text
    static let kLime = Color(hex: 0xDDF3BE)         // selected tab pill
    static let kMint = Color(hex: 0xE3F5D6)         // "+2 more" bubble
    static let kAmber = Color(hex: 0xFFC93C)        // "needs care" ring
    static let kSoilChip = Color(hex: 0xFFF1CC)     // pale yellow chips
    static let kSoilText = Color(hex: 0x7A5200)     // text on those chips
}

extension Font {
    /// Big headings in Lilita One, as in Figma (Resources/Fonts/LilitaOne-Regular.ttf, SIL OFL 1.1, see OFL.txt).
    /// If the font failed to register, SF Rounded Heavy stands in so headings still look bold.
    static func heading(_ size: CGFloat) -> Font {
        KyariFonts.lilitaLoaded ? .custom(KyariFonts.lilita, size: size)
                                : .system(size: size, weight: .heavy, design: .rounded)
    }
}

/// Registers the bundled heading font at launch. Done in code because this project generates its
/// Info.plist from build settings, which can't list fonts (UIAppFonts).
enum KyariFonts {
    static let lilita = "LilitaOne"   // PostScript name inside LilitaOne-Regular.ttf
    private(set) static var lilitaLoaded = false

    static func register() {
        guard !lilitaLoaded, let url = Bundle.main.url(forResource: "LilitaOne-Regular", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        // Check by name: a second registration reports an error even though the font is usable.
        lilitaLoaded = UIFont(name: lilita, size: 12) != nil
    }
}
