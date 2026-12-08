// swift-tools-version: 6.4

// Nucleus carries this manifest on top of swiftlang/swift-java#927 for two
// reasons, and drops it when both are upstream:
// - Dependency resolution: upstream caps swift-collections below 1.7 while it
//   supports Swift 6.1, which conflicts with Nucleus's 1.7 pin, and tracks
//   swift-java-jni-core by branch or an environment-selected path, where
//   Nucleus needs swift-java-jni-core#25 at a pinned submodule commit.
// - Scope: only the runtime library and the extraction plugin, so resolving
//   Nucleus does not fetch benchmark, documentation and test dependencies.

import CompilerPluginSupport
import PackageDescription

let package = Package(
  name: "swift-java",
  platforms: [
    .macOS("27")
  ],
  products: [
    .library(
      name: "SwiftJava",
      type: .dynamic,
      targets: ["SwiftJava", "SwiftJavaRuntimeSupport"]
    ),
    .plugin(
      name: "JExtractSwiftPlugin",
      targets: ["JExtractSwiftPlugin"]
    ),
  ],
  traits: [
    .trait(name: "AndroidCoreLibraryDesugaring")
  ],
  dependencies: [
    .package(path: "../swift-java-jni-core"),
    .package(
      url: "https://github.com/swiftlang/swift-binding-generator-core.git",
      revision: "f2eb39d009b0ce1fb5e5e620edb48aaa32a9ccd4"),
    .package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "604.0.0"),
    .package(url: "https://github.com/apple/swift-argument-parser.git", exact: "1.8.2"),
    .package(url: "https://github.com/apple/swift-system.git", exact: "1.9.0"),
    .package(url: "https://github.com/apple/swift-log.git", exact: "1.17.2"),
    .package(url: "https://github.com/apple/swift-collections.git", from: "1.3.0"),
    .package(
      url: "https://github.com/swiftlang/swift-subprocess.git", "0.4.0"..<"0.5.0",
      traits: ["SubprocessFoundation"]),
  ],
  targets: [
    .macro(
      name: "SwiftJavaMacros",
      dependencies: [
        .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
        .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
      ],
      swiftSettings: [
        .swiftLanguageMode(.v5)
      ]
    ),
    .target(
      name: "SwiftJava",
      dependencies: [
        .product(name: "SwiftJavaJNICore", package: "swift-java-jni-core"),
        "SwiftJavaMacros",
      ],
      exclude: ["swift-java.config"],
      swiftSettings: [
        .swiftLanguageMode(.v5),
        .enableUpcomingFeature("ImplicitOpenExistentials"),
      ]
    ),
    .target(
      name: "SwiftJavaRuntimeSupport",
      dependencies: ["SwiftJava"],
      exclude: ["swift-java.config"],
      swiftSettings: [
        .swiftLanguageMode(.v5)
      ]
    ),

    // ==== Generator support for JExtractSwiftPlugin

    .target(
      name: "JavaUtil",
      dependencies: ["SwiftJava"],
      path: "Sources/JavaStdlib/JavaUtil",
      exclude: ["swift-java.config"],
      swiftSettings: [
        .swiftLanguageMode(.v5)
      ]
    ),
    .target(
      name: "JavaUtilJar",
      dependencies: ["SwiftJava", "JavaUtil"],
      path: "Sources/JavaStdlib/JavaUtilJar",
      exclude: ["swift-java.config"],
      swiftSettings: [
        .swiftLanguageMode(.v5)
      ]
    ),
    .target(
      name: "JavaNet",
      dependencies: ["SwiftJava", "JavaUtil"],
      path: "Sources/JavaStdlib/JavaNet",
      exclude: ["swift-java.config"],
      swiftSettings: [
        .swiftLanguageMode(.v5)
      ]
    ),
    .target(
      name: "JavaLangReflect",
      dependencies: ["SwiftJava", "JavaUtil"],
      path: "Sources/JavaStdlib/JavaLangReflect",
      exclude: ["swift-java.config"],
      swiftSettings: [
        .swiftLanguageMode(.v5)
      ]
    ),
    .target(
      name: "SwiftJavaConfigurationShared",
      dependencies: [
        .product(name: "SwiftExtractConfigurationShared", package: "swift-binding-generator-core")
      ]
    ),
    .target(
      name: "SwiftJavaShared"
    ),
    .target(
      name: "CodePrinting",
      dependencies: ["SwiftJavaConfigurationShared"]
    ),
    .target(
      name: "SwiftJavaToolLib",
      dependencies: [
        .product(name: "Logging", package: "swift-log"),
        .product(name: "OrderedCollections", package: "swift-collections"),
        .product(name: "SwiftBasicFormat", package: "swift-syntax"),
        .product(name: "SwiftSyntax", package: "swift-syntax"),
        .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
        "SwiftJava",
        "JavaUtilJar",
        "JavaLangReflect",
        "JavaNet",
        "SwiftJavaShared",
        "SwiftJavaConfigurationShared",
        "CodePrinting",
        .product(name: "Subprocess", package: "swift-subprocess"),
      ],
      swiftSettings: [
        .swiftLanguageMode(.v5),
        .enableUpcomingFeature("BareSlashRegexLiterals"),
      ]
    ),
    .executableTarget(
      name: "swift-java",
      dependencies: [
        .product(name: "SwiftBasicFormat", package: "swift-syntax"),
        .product(name: "SwiftSyntax", package: "swift-syntax"),
        .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        .product(name: "SystemPackage", package: "swift-system"),
        .product(name: "SwiftExtract", package: "swift-binding-generator-core"),
        "SwiftJava",
        "JavaUtilJar",
        "JavaNet",
        "SwiftJavaToolLib",
        "JExtractSwiftLib",
        "SwiftJavaShared",
        "SwiftJavaConfigurationShared",
      ],
      // The target name must match the product name the plugin invokes; see
      // https://github.com/swiftlang/swift-java/issues/733.
      path: "Sources/SwiftJavaTool",
      swiftSettings: [
        .swiftLanguageMode(.v5),
        .enableUpcomingFeature("BareSlashRegexLiterals"),
        .define(
          "SYSTEM_PACKAGE_DARWIN",
          .when(platforms: [.macOS, .macCatalyst, .iOS, .watchOS, .tvOS, .visionOS])
        ),
        .define("SYSTEM_PACKAGE"),
      ]
    ),
    .target(
      name: "JExtractSwiftLib",
      dependencies: [
        .product(name: "SwiftBasicFormat", package: "swift-syntax"),
        .product(name: "SwiftLexicalLookup", package: "swift-syntax"),
        .product(name: "SwiftIfConfig", package: "swift-syntax"),
        .product(name: "SwiftSyntax", package: "swift-syntax"),
        .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        .product(name: "OrderedCollections", package: "swift-collections"),
        .product(name: "SwiftJavaJNICore", package: "swift-java-jni-core"),
        .product(name: "SwiftExtract", package: "swift-binding-generator-core"),
        "SwiftJavaShared",
        "SwiftJavaConfigurationShared",
        "CodePrinting",
      ],
      swiftSettings: [
        .swiftLanguageMode(.v5),
        .enableUpcomingFeature("BareSlashRegexLiterals"),
      ]
    ),
    .plugin(
      name: "JExtractSwiftPlugin",
      capability: .buildTool(),
      dependencies: ["swift-java"]
    ),
  ]
)
