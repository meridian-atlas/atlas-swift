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
            url: "https://maven.meridianatlas.dev/swift/MeridianAtlas-1.2.1.xcframework.zip",
            checksum: "54a013eb90276fedb8e1573c6eff74e908dfca61ede84219602707e61ed24a85"
        ),
    ]
)
