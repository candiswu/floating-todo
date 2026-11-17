// swift-tools-version:5.9
// Builds with Apple's Command Line Tools alone; full Xcode is not required.
import PackageDescription

let package = Package(
    name: "FloatingTodo",
    platforms: [.macOS(.v14)],
    targets: [
        // Task data, rules and saving. No UI code, so it can be checked on its own.
        .target(name: "FloatingTodoCore"),
        // The app itself: floating window + SwiftUI views.
        .executableTarget(name: "FloatingTodo", dependencies: ["FloatingTodoCore"]),
        // `swift run LogicChecks` runs automated checks of the Core rules.
        // (XCTest needs full Xcode, so this is a tiny stand-in test runner.)
        .executableTarget(name: "LogicChecks", dependencies: ["FloatingTodoCore"]),
    ]
)
