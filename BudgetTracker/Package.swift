// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "BudgetTracker",
    platforms: [
        .iOS(.v16)
    ],
    dependencies: [
        .package(url: "https://github.com/danielgindi/Charts.git", from: "5.0.0")
    ],
    targets: [
        .target(
            name: "BudgetTracker",
            dependencies: ["Charts"]
        )
    ]
)