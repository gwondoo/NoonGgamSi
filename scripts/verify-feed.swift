import CryptoKit
import Foundation

// Validate the actual release assets with the public key embedded in the app.
let directory = URL(fileURLWithPath: CommandLine.arguments[1])
let plist = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2]))
let settings = try PropertyListSerialization.propertyList(from: plist, format: nil) as! [String:Any]
let key = try Curve25519.Signing.PublicKey(rawRepresentation: Data(base64Encoded: settings["SUPublicEDKey"] as! String)!)
let feed = try Data(contentsOf: directory.appendingPathComponent("appcast.xml"))
let archive = try Data(contentsOf: directory.appendingPathComponent("NoonGgamSwi.dmg"))
let text = String(decoding:feed, as:UTF8.self)
func field(_ prefix: String) -> String {
    String(text.components(separatedBy:prefix).last!.prefix { !$0.isWhitespace && $0 != "\"" })
}
let length = Int(field("length: "))!
precondition(key.isValidSignature(Data(base64Encoded:field("edSignature: "))!,for:feed.prefix(length)))
precondition(key.isValidSignature(Data(base64Encoded:field("sparkle:edSignature=\""))!,for:archive))
let version = settings["CFBundleVersion"] as! String
precondition(text.contains("https://github.com/gwondoo/NoonGgamSwi/releases/download/v\(version)/NoonGgamSwi.dmg"))
print("Verified signed appcast and DMG for \(version)")
