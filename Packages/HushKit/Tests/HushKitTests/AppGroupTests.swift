import Foundation
import Testing
@testable import HushKit

@Suite struct AppGroupTests {
    @Test func acceptsAnAppGroupIdentifier() throws {
        #expect(try AppGroup.identifier(fromInfoPlistValue: "group.com.example.hush.shared") == "group.com.example.hush.shared")
    }

    @Test func trimsSurroundingSpaces() throws {
        #expect(try AppGroup.identifier(fromInfoPlistValue: "  group.com.example.hush.shared ") == "group.com.example.hush.shared")
    }

    @Test(arguments: [
        "",                        // build setting was empty
        "group.",                  // prefix only
        "com.example.hush",        // not an app group
        "$(HUSH_APP_GROUP)",       // build setting was never substituted
        "group.$(HUSH_BUNDLE_ID_PREFIX).hush.shared",
    ])
    func rejectsUnusableValues(_ value: String) {
        #expect(throws: AppGroupError.notConfigured) {
            try AppGroup.identifier(fromInfoPlistValue: value)
        }
    }

    @Test func rejectsMissingOrNonStringValues() {
        #expect(throws: AppGroupError.notConfigured) { try AppGroup.identifier(fromInfoPlistValue: nil) }
        #expect(throws: AppGroupError.notConfigured) { try AppGroup.identifier(fromInfoPlistValue: 42) }
    }

    @Test func readsTheIdentifierFromABundlesInfoPlist() throws {
        let bundle = try TemporaryBundle(infoPlist: [AppGroup.infoPlistKey: "group.com.example.hush.shared"])
        defer { bundle.remove() }

        #expect(try AppGroup.identifier(in: bundle.bundle) == "group.com.example.hush.shared")
    }

    @Test func aBundleWithoutTheKeyIsNotConfigured() throws {
        let bundle = try TemporaryBundle(infoPlist: ["CFBundleName": "NoGroup"])
        defer { bundle.remove() }

        #expect(throws: AppGroupError.notConfigured) { try AppGroup.identifier(in: bundle.bundle) }
        #expect(throws: AppGroupError.notConfigured) { try AppGroup.storageDirectory(in: bundle.bundle) }
    }
}

/// A throwaway bundle on disk, so tests can read a real Info.plist.
private struct TemporaryBundle {
    let url: URL
    let bundle: Bundle

    init(infoPlist: [String: Any]) throws {
        url = FileManager.default.temporaryDirectory
            .appending(path: "HushKitTests-\(UUID().uuidString).bundle", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let data = try PropertyListSerialization.data(fromPropertyList: infoPlist, format: .xml, options: 0)
        try data.write(to: url.appending(path: "Info.plist"))
        bundle = try #require(Bundle(url: url))
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}
