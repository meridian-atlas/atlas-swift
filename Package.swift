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
            url: "https://maven.meridianatlas.dev/swift/MeridianAtlas-1.0.0.xcframework.zip",
            checksum: "93edd8257642f9295a6308217b9c8232b36acc4f9e18843c0f778ed7b516c719"
        ),
    ]
)
