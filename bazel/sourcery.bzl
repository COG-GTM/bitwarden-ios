"""Hermetic replacement for the XcodeGen `SourceryTarget` pre-build script (Scripts/generate-mocks.sh)."""

_SwiftSrcsInfo = provider(
    doc = "Swift sources of a target and its deps; stands in for the BITWARDEN_SDK_PATH checkout.",
    fields = ["srcs"],
)

def _swift_srcs_aspect_impl(target, ctx):
    srcs = [f for f in getattr(ctx.rule.files, "srcs", []) if f.extension == "swift"]
    deps = getattr(ctx.rule.attr, "deps", [])
    return [_SwiftSrcsInfo(srcs = depset(srcs, transitive = [d[_SwiftSrcsInfo].srcs for d in deps if _SwiftSrcsInfo in d]))]

_swift_srcs_aspect = aspect(
    implementation = _swift_srcs_aspect_impl,
    attr_aspects = ["deps"],
)

_COMMAND = """
set -euo pipefail
SOURCERY="$PWD/$1"
CONFIG="$2"
OUT="$PWD/$3"
shift 3
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/sdk"
for f in "$@"; do
    case "$f" in
        sdk:*) cp -L "${f#sdk:}" "$WORK/sdk/" ;;
        *) mkdir -p "$WORK/$(dirname "$f")" && cp -L "$f" "$WORK/$f" ;;
    esac
done
export BITWARDEN_SDK_PATH="$WORK/sdk"
"$SOURCERY" --config "$WORK/$CONFIG" --disableCache --quiet
cp "$WORK/$(dirname "$CONFIG")/Generated/AutoMockable.generated.swift" "$OUT"
"""

def _sourcery_mocks_impl(ctx):
    out = ctx.actions.declare_file(ctx.attr.name + "/AutoMockable.generated.swift")
    sdk_srcs = depset(transitive = [d[_SwiftSrcsInfo].srcs for d in ctx.attr.sdk]).to_list()
    lib_srcs = depset(transitive = [d[_SwiftSrcsInfo].srcs for d in ctx.attr.libs]).to_list()
    args = ctx.actions.args()
    args.add(ctx.executable._sourcery)
    args.add(ctx.file.config)
    args.add(out)
    args.add_all(ctx.files.srcs + lib_srcs + ctx.files._templates + [ctx.file.config])
    args.add_all(sdk_srcs, format_each = "sdk:%s")
    ctx.actions.run_shell(
        command = _COMMAND,
        arguments = [args],
        inputs = depset(ctx.files.srcs + lib_srcs + ctx.files._templates + [ctx.file.config] + sdk_srcs),
        tools = [ctx.executable._sourcery],
        outputs = [out],
        mnemonic = "Sourcery",
        progress_message = "Generating Sourcery mocks for %{label}",
    )
    return [DefaultInfo(files = depset([out]))]

sourcery_mocks = rule(
    implementation = _sourcery_mocks_impl,
    doc = "Runs `<pkg>/Sourcery/sourcery.yml` with the AutoMockable template and outputs AutoMockable.generated.swift.",
    attrs = {
        "config": attr.label(allow_single_file = [".yml"], mandatory = True),
        "libs": attr.label_list(
            aspects = [_swift_srcs_aspect],
            doc = "Swift libraries from other packages whose sources the config lists by workspace path.",
        ),
        "sdk": attr.label_list(
            aspects = [_swift_srcs_aspect],
            doc = "Swift libraries whose sources are exposed to the config as ${BITWARDEN_SDK_PATH}.",
        ),
        "srcs": attr.label_list(allow_files = [".swift"], mandatory = True),
        "_sourcery": attr.label(
            default = "@sourcery//:bin/sourcery",
            allow_single_file = True,
            executable = True,
            cfg = "exec",
        ),
        "_templates": attr.label_list(
            default = ["//:Sourcery/Templates/AutoMockable.stencil"],
            allow_files = True,
        ),
    },
)
