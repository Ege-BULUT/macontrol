import Foundation
import MacontrolCore
import WinSDK

extension URL {
    /// Shows the item selected in a File Explorer window. Never opens or runs it.
    func revealInFinder() {
        let path = path.replacingOccurrences(of: "/", with: "\\")
        CoInitializeEx(nil, DWORD(COINIT_APARTMENTTHREADED.rawValue))
        guard let item = path.withCString(encodedAs: UTF16.self, { ILCreateFromPathW($0) }) else { return }
        SHOpenFolderAndSelectItems(item, 0, nil, 0)
        ILFree(item)
    }
}
