import AppKit

enum ClipboardService {
    static let autoClearDelay: TimeInterval = 30

    static func copy(_ value: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(value, forType: .string)
        // Asks clipboard-history apps not to record this copy (a widely followed convention).
        pasteboard.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
        let changeCountAtCopy = pasteboard.changeCount

        DispatchQueue.main.asyncAfter(deadline: .now() + autoClearDelay) {
            // Only clear if nothing else has been copied since (changeCount unchanged).
            if NSPasteboard.general.changeCount == changeCountAtCopy {
                NSPasteboard.general.clearContents()
            }
        }
    }
}
