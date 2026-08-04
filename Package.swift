// swift-tools-version:5.7
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "AdtalosAdKitAMPSBZAdapter",
    platforms: [
        .iOS(.v12)
    ],
    products: [
        .library(
            name: "AdtalosAdKitAMPSBZAdapter",
            targets: ["AdtalosAdKitAMPSBZAdapter"]
        )
    ],
    dependencies: [
	
    ],
    targets: [
        .binaryTarget(
            name: "AdtalosAdKitAMPSBZAdapter",
	    path: "AdtalosAdKitAMPSBZAdapter.xcframework"
        )
    ]
)


