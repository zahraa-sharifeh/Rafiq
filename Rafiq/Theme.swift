import SwiftUI
import UIKit

extension Color {
    static let rafiqBackground = Color(uiColor: UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 0.071, green: 0.067, blue: 0.059, alpha: 1)
        }
        return UIColor(red: 0.957, green: 0.941, blue: 0.902, alpha: 1)
    })

    static let rafiqSurface = Color(uiColor: UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 0.165, green: 0.153, blue: 0.133, alpha: 1)
        }
        return UIColor(red: 1.0, green: 0.988, blue: 0.969, alpha: 1)
    })

    static let rafiqUserBubble = Color(uiColor: UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 0.878, green: 0.643, blue: 0.353, alpha: 1)
        }
        return UIColor(red: 0.431, green: 0.243, blue: 0.133, alpha: 1)
    })

    static let rafiqOnUser = Color(uiColor: UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 0.110, green: 0.098, blue: 0.082, alpha: 1)
        }
        return UIColor(red: 1.0, green: 0.988, blue: 0.969, alpha: 1)
    })

    static let rafiqAssistantBubble = Color(uiColor: UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 0.220, green: 0.204, blue: 0.176, alpha: 1)
        }
        return UIColor(red: 0.906, green: 0.878, blue: 0.824, alpha: 1)
    })

    static let rafiqDanger = Color(uiColor: UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 0.910, green: 0.478, blue: 0.392, alpha: 1)
        }
        return UIColor(red: 0.541, green: 0.188, blue: 0.141, alpha: 1)
    })

    static let rafiqDangerSurface = Color(uiColor: UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 0.290, green: 0.145, blue: 0.122, alpha: 1)
        }
        return UIColor(red: 0.980, green: 0.910, blue: 0.886, alpha: 1)
    })

    static let rafiqMic = Color(red: 0.769, green: 0.518, blue: 0.290)
    static let rafiqMicIcon = Color(red: 0.110, green: 0.098, blue: 0.082)
}
