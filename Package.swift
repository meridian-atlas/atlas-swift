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
            url: "https://maven.meridianatlas.dev/swift/MeridianAtlas-1.0.1.xcframework.zip",
            checksum: "290f82b3d5459e3a7e7ddb29d655a1e3e7ddbf9ff71d0a0e751044ed853020fc"
        ),
    ]
)
