import AppKit

/// Apple's Liquid Glass (macOS 26 Tahoe). On older macOS, or when built with an Xcode older than 26,
/// nothing changes and the frosted NSVisualEffectView materials stay as they were.
@MainActor
enum Glass {
    /// True when this Mac draws Liquid Glass.
    static var isAvailable: Bool {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) { return true }
        #endif
        return false
    }

    /// Puts a rounded Liquid Glass pane behind everything in `view`, inset from its edges.
    static func addPane(to view: NSView, inset: CGFloat, cornerRadius: CGFloat, tint: NSColor? = nil) {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.cornerRadius = cornerRadius
            glass.tintColor = tint
            glass.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(glass, positioned: .below, relativeTo: nil)
            NSLayoutConstraint.activate([
                glass.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: inset),
                glass.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -inset),
                glass.topAnchor.constraint(equalTo: view.topAnchor, constant: inset),
                glass.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -inset),
            ])
        }
        #endif
    }
}
