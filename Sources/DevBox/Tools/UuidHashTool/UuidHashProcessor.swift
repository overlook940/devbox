import CryptoKit
import Foundation

struct HashDigests: Equatable {
    let md5: String
    let sha1: String
    let sha256: String
    let sha512: String
}

enum UuidHashProcessor {
    static func generateUUIDs(count: Int, uppercase: Bool, includeHyphens: Bool) -> [String] {
        let clamped = max(1, min(count, 50))
        return (0..<clamped).map { _ in
            var value = UUID().uuidString
            if !includeHyphens {
                value = value.replacingOccurrences(of: "-", with: "")
            }
            return uppercase ? value.uppercased() : value.lowercased()
        }
    }

    static func computeHashes(for text: String, uppercase: Bool = false) -> HashDigests {
        let data = Data(text.utf8)
        let md5 = hexString(Insecure.MD5.hash(data: data), uppercase: uppercase)
        let sha1 = hexString(Insecure.SHA1.hash(data: data), uppercase: uppercase)
        let sha256 = hexString(SHA256.hash(data: data), uppercase: uppercase)
        let sha512 = hexString(SHA512.hash(data: data), uppercase: uppercase)
        return HashDigests(md5: md5, sha1: sha1, sha256: sha256, sha512: sha512)
    }

    private static func hexString<D: Digest>(_ digest: D, uppercase: Bool) -> String {
        let format = uppercase ? "%02X" : "%02x"
        return digest.map { String(format: format, $0) }.joined()
    }
}
