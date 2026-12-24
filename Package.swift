// swift-tools-version: 5.9
// Meridian Atlas for iOS: the SDK as a compiled XCFramework (Meridian Atlas SDK Licence: LICENSE.txt).
import PackageDescription
let package = Package(
    name: "MeridianAtlas",
    platforms: [.iOS(.v15)],
    products: [.library(name: "MeridianAtlas", targets: ["MeridianAtlas"])],
    targets: [
        .binaryTarget(
            name: "MeridianAtlas",
            url: "https://maven.meridianatlas.dev/swift/MeridianAtlas-1.3.0.xcframework.zip",
            checksum: "47da1dd0fdb266ad1f6f7930926e7bd9384f1169e56c996e9bb5057c1494f44e"
        ),
    ]
)
