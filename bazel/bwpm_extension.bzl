"""Shared macros for the project-pm.yml iOS app extensions (CHAR-176)."""

load("@bazel_skylib//rules:expand_template.bzl", "expand_template")
load("@build_bazel_rules_apple//apple:ios.bzl", "ios_extension", "ios_unit_test")
load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

# Build settings rules_apple doesn't substitute in Info.plist / entitlements: project-pm.yml (MARKETING_VERSION,
# CURRENT_PROJECT_VERSION) and Configs/Common-bwpm.xcconfig (BASE_BUNDLE_ID, DEVELOPMENT_TEAM for AppIdentifierPrefix).
BASE_BUNDLE_ID = "com.8bit.bitwarden"

def _substitutions(module_name):
    return {
        "$(AppIdentifierPrefix)": "LTZ2PFU5D6.",
        "$(BASE_BUNDLE_ID)": BASE_BUNDLE_ID,
        "$(CURRENT_PROJECT_VERSION)": "1",
        "$(MARKETING_VERSION)": "2026.4.0",
        "$(PRODUCT_MODULE_NAME)": module_name,
    }

def bwpm_extension(name, bundle_id_suffix, infoplist, entitlements, deps, resources = [], app_icons = []):
    """`app-extension` target of project-pm.yml (CommonTarget template, iOS 15).

    Creates `:<name>_lib` (module `<name>`) and the public `:<name>` ios_extension.
    """
    expand_template(
        name = name + "_infoplist",
        out = name + ".bazel/Info.plist",
        substitutions = _substitutions(name),
        template = infoplist,
    )
    expand_template(
        name = name + "_entitlements",
        out = name + ".bazel/" + name + ".entitlements",
        substitutions = _substitutions(name),
        template = entitlements,
    )
    swift_library(
        name = name + "_lib",
        srcs = native.glob(
            ["**/*.swift"],
            exclude = [
                "**/*Tests.*",
                "**/TestHelpers/**",
            ],
        ),
        # Xcode sets APPLICATION_EXTENSION_API_ONLY for app-extension targets.
        copts = ["-application-extension"],
        module_name = name,
        visibility = ["//visibility:public"],
        deps = deps,
    )
    ios_extension(
        name = name,
        app_icons = app_icons,
        bundle_id = BASE_BUNDLE_ID + "." + bundle_id_suffix,
        entitlements = ":" + name + "_entitlements",
        families = [
            "iphone",
            "ipad",
        ],
        infoplists = [":" + name + "_infoplist"],
        minimum_os_version = "15.0",
        resources = resources,
        visibility = ["//visibility:public"],
        deps = [":" + name + "_lib"],
    )

def bwpm_extension_tests(name, extension):
    """`bundle.unit-test` target of project-pm.yml (TestTarget template + GlobalTestHelpers), without a test host."""
    swift_library(
        name = name + "Lib",
        testonly = True,
        srcs = native.glob(
            [
                "**/*Tests.swift",
                "**/TestHelpers/**/*.swift",
            ],
            exclude = [
                "**/*SnapshotTests.*",
                "**/*ViewInspectorTests.*",
            ],
            allow_empty = True,
        ) + ["//:GlobalTestHelpers"],
        module_name = name,
        deps = [
            ":" + extension + "_lib",
            "//BitwardenKit",
            "//BitwardenKit:BitwardenKitMocks",
            "//BitwardenSdkMocks",
            "//BitwardenShared",
            "//TestHelpers",
        ],
    )
    ios_unit_test(
        name = name,
        bundle_id = "com.8bit." + name,
        data = [":" + extension],
        # The test bundles only compile GlobalTestHelpers for now; no XCTest cases run.
        env = {
            "ERROR_ON_NO_TESTS_RAN": "0",
            "TZ": "UTC",
        },
        infoplists = ["Application/TestHelpers/Support/Info.plist"],
        minimum_os_version = "15.0",
        runner = "//bazel:test_runner",
        deps = [":" + name + "Lib"],
    )
