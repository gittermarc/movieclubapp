import Foundation
import Testing

private final class FixtureTestBundleAnchor: NSObject {}

struct FixtureLoaderTests {
    @Test func everyFixtureIsReadableInsideTheUnitTestBundle() throws {
        let bundle = Bundle(for: FixtureTestBundleAnchor.self)
        #expect(bundle.bundleURL.pathExtension == "xctest")
        let root = try #require(bundle.resourceURL)
        let components = root.resolvingSymlinksInPath().pathComponents
        let catalog = EmbeddedFixtureCatalog.contentsByName
        #expect(!catalog.isEmpty)
        var files = Set<URL>()
        for (name, text) in catalog {
            // Require a file even though data(named:) can use an embedded copy.
            let url = try FixtureLoader.fixtureURL(named: name).resolvingSymlinksInPath()
            let inTestBundle = url.pathComponents.starts(with: components)
            #expect(inTestBundle)
            let isNew = files.insert(url).inserted
            #expect(isNew)
            let bytes = try Data(contentsOf: url)
            let loaded = try FixtureLoader.data(named: name)
            #expect(bytes == Data(text.utf8))
            #expect(loaded == bytes)
        }
    }

    @Test func unknownPathsCannotAliasAnExistingFixture() {
        let file = "small-group-users.json"
        for name in [file, "CloudRouting/" + file, "../Persistence/" + file, "missing.json"] {
            #expect(throws: FixtureLoaderError.self) {
                _ = try FixtureLoader.data(named: name)
            }
        }
    }
}
