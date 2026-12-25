import Foundation
import MacontrolCore
import WinSDK

/// Puts a downloaded macontrol in the place of the one that is running. Windows lets the files of a running program be
/// renamed, but not replaced: the old ones go into a folder `previous` beside them, and the new ones take their names.
public enum AppReplacement {
    public enum Failure: Error, Equatable {
        case notUnpacked, notOurs, wrongVersion
        case notReplaced(String)
    }

    /// The public half of the key that signs macontrol for the Mac too: an RSA modulus, the exponent is 65537.
    /// scripts/sign-windows.sh has the other half.
    static let key = Data(base64Encoded: "laErH6rJCkJMp9Hv7cT12XluChtn4YiG7tGsVV2RgKsaTXVe2ZA/PYcp6dAkt43mlNsxpnN9RWccPINpYSSjw+dCuJFLJ3hoqYV6kJ6sNxwyhtiZ4A/qeZl+iiXSiteaRLnMUMI0uSsuOQwkynelkaH9sgSHyAYmzy14s6NeP+tK3+PDldv/B47TXilKyuplvRqDKS39Cja5bGLpPEGEbR8AkWixfg5L/IbPodFlKDNaSl2U75Hdlsk9bcHzawdm+oo/19S+pTNBHBooZ1VvfSN/9NbtRQz/9f4OdmDQRZgnf3sXbA3OC1Wxxyv4pLkliXNOMhO+Ecskno2qr253CQ==")!

    /// Unpacks `zip` and swaps its files with those in `folder`. Its top folder names the version, and is signed with the
    /// rest: an older release under a new name stays out.
    public static func install(_ zip: URL, signature: Data, over folder: URL, version: ReleaseNumber) throws {
        try install(zip, signature: signature, over: folder, version: version, key: key)
    }

    static func install(_ zip: URL, signature: Data, over folder: URL, version: ReleaseNumber, key: Data) throws {
        guard let data = try? Data(contentsOf: zip), isSigned(data, by: key, signature: signature) else { throw Failure.notOurs }
        let previous = folder.path + "/previous", new = "\(previous)/mctl-\(version)-windows-x86_64"
        do {
            // The one an earlier update left. It can't go while another program holds one of its files.
            if (try? WindowsFile(previous)) != nil { _ = try RecycleBin(for: previous).take(WindowsFile(previous, access: movable), from: previous, size: 0) }
            try FileManager.default.createDirectory(atPath: previous, withIntermediateDirectories: false)
        } catch {
            throw Failure.notReplaced("\(error.localizedDescription) Close every other mctl and try again.")
        }
        // What was checked, not what lies there by now.
        let checked = URL(fileURLWithPath: previous + "/update.zip")
        guard (try? data.write(to: checked)) != nil, unpack(checked, into: previous) else { throw Failure.notUnpacked }
        guard (try? WindowsFile(new + "/mctl.exe")) != nil, let names = try? FileManager.default.contentsOfDirectory(atPath: new) else { throw Failure.wrongVersion }
        var moved: [(from: String, to: String)] = []
        do {
            for name in names {
                let place = folder.path + "/" + name
                for (from, to) in [(place, previous + "/" + name), (new + "/" + name, place)] where from != place || (try? WindowsFile(place)) != nil {
                    try WindowsFile(from, access: movable).move(to: to)
                    moved.append((from, to))
                }
            }
        } catch {
            for (from, to) in moved.reversed() { try? WindowsFile(to, access: movable).move(to: from) }
            throw Failure.notReplaced(error.localizedDescription)
        }
    }

    private static let movable = WindowsFile.readAttributes | WindowsFile.delete

    /// Windows' own tar, which reads zip files since Windows 10 1803.
    private static func unpack(_ zip: URL, into folder: String) -> Bool {
        var buffer = [UInt16](repeating: 0, count: 300)
        let length = Int(GetSystemDirectoryW(&buffer, UInt32(buffer.count)))
        let tar = Process()
        tar.executableURL = URL(fileURLWithPath: String(decoding: buffer.prefix(length), as: UTF16.self) + "\\tar.exe")
        tar.arguments = ["-xf", zip.path.replacingOccurrences(of: "/", with: "\\"), "-C", folder.replacingOccurrences(of: "/", with: "\\")]
        tar.standardOutput = FileHandle.nullDevice
        tar.standardError = FileHandle.nullDevice
        guard (try? tar.run()) != nil else { return false }
        tar.waitUntilExit()
        return tar.terminationStatus == 0
    }

    /// An RSA signature over the SHA-256 of `data`, as `openssl dgst -sha256 -sign` makes it.
    static func isSigned(_ data: Data, by key: Data, signature: Data) -> Bool {
        guard signature.count == key.count, !data.isEmpty, data.count < Int(UInt32.max) else { return false }
        var provider: HCRYPTPROV = 0, imported: HCRYPTKEY = 0, hash: HCRYPTHASH = 0
        // PROV_RSA_AES, and CRYPT_VERIFYCONTEXT: no key of the user is opened.
        guard CryptAcquireContextW(&provider, nil, nil, 24, 0xF000_0000) else { return false }
        defer { CryptReleaseContext(provider, 0) }
        // PUBLICKEYBLOB for CALG_RSA_SIGN: "RSA1", the length in bits, the exponent, and the modulus with its last byte first.
        let blob: [UInt8] = [6, 2, 0, 0, 0, 0x24, 0, 0] + Array("RSA1".utf8) + littleEndian(UInt32(key.count * 8)) + littleEndian(65537) + key.reversed()
        guard CryptImportKey(provider, blob, UInt32(blob.count), 0, 0, &imported) else { return false }
        defer { CryptDestroyKey(imported) }
        // CALG_SHA_256
        guard CryptCreateHash(provider, 0x800C, 0, 0, &hash) else { return false }
        defer { CryptDestroyHash(hash) }
        guard data.withUnsafeBytes({ CryptHashData(hash, $0.bindMemory(to: UInt8.self).baseAddress, UInt32(data.count), 0) }) else { return false }
        return CryptVerifySignatureW(hash, Array(signature.reversed()), UInt32(signature.count), imported, nil, 0)
    }

    private static func littleEndian(_ value: UInt32) -> [UInt8] { (0..<4).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) } }
}
