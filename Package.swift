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
            url: "https://maven.meridianatlas.dev/swift/MeridianAtlas-1.2.2.xcframework.zip",
            checksum: "36fdc7952c18026edbbc66ea6ad2955d6cabf7040ce73922ccbf4a5c98439c06"
        ),
    ]
)
