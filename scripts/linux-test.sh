#!/bin/bash
# Builds and tests MetalCreator on Linux in Docker (OrbStack on this Mac runs aarch64 containers; CI runs the same script
# on x86_64 and aarch64 runners). Cross-platform spec 2.5, 2.6.
#
#   scripts/linux-test.sh [build|test|acceptance|smoke|package|kernels|all] [swift test arguments]    default: all
#     build   swift build
#     test    swift test, judged by the pass rule below. Arguments after `test` (for example `--filter CreatorOCCTTests`) go to
#             swift test and switch the count rule off: only the exit code and the issue lines are judged.
#     smoke   the app's --self-test, then --smoke-test 20 (the real window over SDL's offscreen renderers: a first frame within 20 s,
#             and the 3D viewport drew in it)
#     package scripts/package-linux.sh and scripts/package-appimage.sh in the image (the second downloads appimagetool and the
#             AppImage runtime, pinned by version and sha256: it needs the network), then the tarball and the AppImage in dist/ are
#             each run in a clean ubuntu:24.04 (no Swift, no /opt/occt, no MetalUI checkout, no FUSE) and must pass --version and
#             --self-test there (the AppImage with --appimage-extract-and-run); the desktop entry is validated
#     all     build, test and smoke, in that order (not package: a release build is slow)
#     acceptance  the small knurled handle's acceptance test alone (METALCREATOR_ACCEPTANCE=1, swift test --filter KnurledHandleAcceptanceTests),
#             after `test`, reusing its build: its CPU load starved time-limited tests when it ran in the parallel suite. Passes only with
#             exit 0, exactly one "Test run with" line, the test's own "passed" line (a skipped one prints "skipped"), and no "recorded an issue" or "failed after" line
#     kernels exports the implicit engine's generated HLSL kernels and compiles them offline into .build/generated-kernels (plan xp-c; until MetalUI XP-G25)
#   scripts/linux-test.sh clean                     removes this track's build volume
#
# Needs MetalUI checked out beside this repository (../MetalUI), which Package.swift's path dependency expects. The repository
# is mounted read-write and MetalUI read-only; build products live in a named volume, so macOS's .build is untouched and a
# rerun is incremental.
#
# Pass rule for `test` (spec 2.5): exit 0, no "recorded an issue" or "failed after" line, and EXPECTED_TEST_RUNS lines
# "Test run with" (one per test target that has tests: sixteen on Linux, Windows and macOS (fourteen since xp-2 put CreatorOCCTTests on
# every platform; DR-1 added CreatorDrawingTests and CreatorDrawingEditorTests).
#
# The image draws on Mesa's lavapipe, a CPU Vulkan driver, so the SDL_GPU viewport renders here with no GPU in the machine. Every
# container sets XP_REQUIRE_GPU=1: the viewport's renderer suites skip when no SDL_GPU device answers, and with this set a missing
# device fails SDLGPUAvailabilityTests instead, so a runner that lost its driver cannot pass by running none of them (MetalUI's
# METALUI_REQUIRE_GPU).
#
# The viewport's HLSL shaders (Sources/CreatorViewport/Shaders) are compiled by `swift build` itself (plan xp-3, user decision U1(b); MetalUI's
# build-tool plugin CompileShadersOnBuild, BS-D): every container sets METALUI_SHADERCROSS to the image's SDL_shadercross
# (/opt/shadercross, pinned in scripts/shadercross.env; the Dockerfile's `shadercross` stage, built once and cached like OpenCascade's). The
# output lives in the build volume (CreatorViewport's resource bundle); editing a shader or common.hlsli reruns only the compile. If shadercross
# is missing or a shader fails, the build stops with MetalUI's message naming the tool and its pinned commit. Nothing compiled is checked in.
#
# Environment: XP_TRACK names the track (default xp-1), which names the container and the volume, so a script run kills only
# its own container. EXPECTED_TEST_RUNS overrides the count (16 today). IMAGE names the image this script builds and runs
# (default metalcreator-linux:latest; a track that must not replace another's image sets its own). OpenCascade is built from
# source in an image stage, which is the slow part: OCCT_IMAGE names an image that already holds /opt/occt (CI builds the
# stage alone with buildx and its layer cache and passes the result), else the stage is built here and Docker's layer cache
# keeps it. OCCT_JOBS sets the parallelism of
# that OpenCascade build (default 6; a different value is a different Docker cache key and rebuilds OpenCascade). SHADERCROSS_IMAGE
# and SHADERCROSS_JOBS do the same for the `shadercross` stage (CI passes the image it built with buildx).
set -euo pipefail

cd "$(dirname "$0")/.."
REPO=$PWD
if [ ! -d ../MetalUI ]; then
    echo "scripts/linux-test.sh: MetalUI must be checked out beside this repository (../MetalUI)." >&2
    exit 2
fi
METALUI=$(cd ../MetalUI && pwd -P)

TRACK=${XP_TRACK:-xp-1}
EXPECTED_TEST_RUNS=${EXPECTED_TEST_RUNS:-16}
# MetalUI's base image is tagged with a hash of its recipe (the Dockerfile and the context files it COPYs), so a local image built from an
# older MetalUI (XP-G33: before SDL had its X11 and Wayland drivers) is never reused for a newer pin: a new recipe is a new tag, built once.
BASE_CONTEXT="$METALUI/Backends/SDL"
BASE_HASH=$(cat "$BASE_CONTEXT/linux/Dockerfile" "$BASE_CONTEXT/scripts/check-video-drivers.c" "$BASE_CONTEXT/scripts/fetch-accesskit.py" | shasum -a 256 | cut -c1-12)
BASE_IMAGE=metalui-portable:$BASE_HASH
IMAGE=${IMAGE:-metalcreator-linux:latest}
NAME=$TRACK-linux
VOLUME=$TRACK-linux-build
LOG=${TMPDIR:-/tmp}/$TRACK-linux-test.log

step=${1:-all}
shift || true
TEST_ARGS=("$@")
if [ "$step" = clean ]; then
    docker volume rm "$VOLUME" >/dev/null 2>&1 || true
    exit 0
fi

if ! docker image inspect "$BASE_IMAGE" >/dev/null 2>&1; then
    echo "Building $BASE_IMAGE from MetalUI's recipe (once; it builds SDL3 from source, with SDL's X11 and Wayland drivers)..."
    docker build -t "$BASE_IMAGE" -f "$BASE_CONTEXT/linux/Dockerfile" "$BASE_CONTEXT"
fi
if [ "${METALCREATOR_IMAGE_PREBUILT:-}" != 1 ]; then
    docker build -q -t "$IMAGE" --build-arg "BASE=$BASE_IMAGE" ${OCCT_IMAGE:+--build-arg "OCCT_IMAGE=$OCCT_IMAGE"} \
        ${OCCT_JOBS:+--build-arg "OCCT_JOBS=$OCCT_JOBS"} ${SHADERCROSS_IMAGE:+--build-arg "SHADERCROSS_IMAGE=$SHADERCROSS_IMAGE"} \
        ${SHADERCROSS_JOBS:+--build-arg "SHADERCROSS_JOBS=$SHADERCROSS_JOBS"} - < scripts/linux/Dockerfile >/dev/null
fi

# Runs `$1` in the image, from the repository, with the build volume (and `$DOCKER_EXTRA`, if set); stops only this track's own
# container. MetalUI's run-time shader compiler (XP-G25) is the image's SDL_shadercross build; the variable names its directory (MetalUI
# `docs/packaging.md` 4b); METALUI_SHADERCROSS is the compiler of the build-tool plugin (4a). The package checks run in a clean ubuntu:24.04 without it.
# A crash is backtraced with symbol tables only (`symbolicate=fast`): the full DWARF symbolication crashed the backtracer itself on CI
# (2026-11-02, CreatorImplicitTests), which left no frames of the real crash.
in_container() {
    docker rm -f "$NAME" >/dev/null 2>&1 || true
    # shellcheck disable=SC2086
    docker run --rm --name "$NAME" \
        -e XP_REQUIRE_GPU=1 -e SWIFT_BACKTRACE=enable=yes,symbolicate=fast -e METALUI_SHADERCROSS=/opt/shadercross/bin/shadercross -e METALUI_SHADERCROSS_LIB=/opt/shadercross/lib -v "$REPO":/work/MetalCreator -v "$METALUI":/work/MetalUI:ro -v "$VOLUME":/build ${DOCKER_EXTRA:-} \
        "$IMAGE" bash -ec "$1"
}

# The implicit engine's generated kernels, compiled offline for the tests (plan xp-c, task 3): export them with the test target, then compile the new ones.
compile_kernels() {
    in_container 'XP_EXPORT_KERNELS=1 swift test --scratch-path /build --filter GeneratedKernelExport >/dev/null \
        && METALUI_TOOLS_SCRATCH=/build/metalui-tools scripts/compile-generated-kernels.sh'
}

do_build() {
    in_container 'swift build --scratch-path /build'
}

do_smoke() {
    in_container 'bin=$(swift build --scratch-path /build --show-bin-path)/MetalCreatorApp
        "$bin" --self-test
        "$bin" --smoke-test 20'
}

# The release tarball and AppImage, built in the image and then run where nothing of the build machine exists (no Swift, no
# /opt/occt, no FUSE).
do_package() {
    local arch
    arch=$(uname -m | sed 's/arm64/aarch64/')
    rm -f dist/MetalCreator-*-linux-"$arch".tar.gz dist/MetalCreator-*-linux-"$arch".AppImage
    DOCKER_EXTRA="-v $VOLUME-package:/build-package" in_container '
        desktop-file-validate packaging/linux/com.metalcreator.MetalCreator.desktop
        METALCREATOR_SCRATCH=/build-package scripts/package-linux.sh
        scripts/package-appimage.sh'
    local tarball appimage
    tarball=$(ls dist/MetalCreator-*-linux-*.tar.gz | head -n 1)
    echo "Checking $tarball in a clean ubuntu:24.04..."
    docker rm -f "$NAME-clean" >/dev/null 2>&1 || true
    docker run --rm --name "$NAME-clean" -e SDL_VIDEO_DRIVER=offscreen -v "$REPO/dist":/dist:ro ubuntu:24.04 bash -ec '
        set -o pipefail
        test ! -e /opt/occt && test ! -e /work
        mkdir /tmp/unpacked && tar -xzf /dist/'"$(basename "$tarball")"' -C /tmp/unpacked
        cd /tmp/unpacked/MetalCreator-*
        ./MetalCreator --version
        if ldd metalcreator-mcp | grep -q "not found"; then echo "metalcreator-mcp does not load: $(ldd metalcreator-mcp | grep "not found")" >&2; exit 1; fi
        printf '"'"'%s\n'"'"' '"'"'{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"verify","version":"1"}}}'"'"' | ./metalcreator-mcp --socket /nonexistent/x.sock | head -n 1 | grep -q "isn'"'"'t running"
        ./MetalCreator --self-test | tee /tmp/self.txt
        grep -q "^ok   implicit compiler: .*libSDL3_shadercross" /tmp/self.txt
        for f in libSDL3_shadercross.so.0 libdxcompiler.so libspirv-cross-c-shared.so.0; do
            test -s "lib/$f"
            if ldd "lib/$f" | grep -q "not found"; then echo "lib/$f does not load: $(ldd "lib/$f" | grep "not found")" >&2; exit 1; fi
        done
        LD_DEBUG=libs ./MetalCreator --self-test >/dev/null 2>/tmp/ld-compiler.txt
        grep -q "calling init: .*/lib/libdxcompiler.so" /tmp/ld-compiler.txt
        if grep -q /opt/shadercross /tmp/ld-compiler.txt; then echo "the loader searched /opt/shadercross" >&2; exit 1; fi
        mkdir /tmp/without && cp -a . /tmp/without/pkg && rm /tmp/without/pkg/lib/libSDL3_shadercross.so.0
        if /tmp/without/pkg/MetalCreator --self-test >/tmp/without.txt 2>&1; then echo "--self-test passed without the shader compiler" >&2; exit 1; fi
        grep -q "^FAIL implicit compiler: shader compiler library not found" /tmp/without.txt
        LD_DEBUG=libs ./MetalCreator --version >/dev/null 2>/tmp/ld.txt
        grep -q "RUNPATH from file ./MetalCreator" /tmp/ld.txt
        if grep -q /opt/occt /tmp/ld.txt; then echo "the loader searched /opt/occt" >&2; exit 1; fi
        test -f MetalUISDLShaders/SOURCE.sha256 && ls lib | grep -q "^libTKernel.so.7.9$"
        test -f MetalUIAppShaders/SOURCE.sha256 && test -s MetalUIAppShaders/mesh.vert.spv
        cd share/doc/metalcreator
        for f in NOTICE.txt LICENSE_LGPL_21.txt OCCT_LGPL_EXCEPTION.txt SDL3-LICENSE.txt Swift-LICENSE.txt SDL3_shadercross-LICENSE.txt \
                 DirectXShaderCompiler-LICENSE.TXT DirectXShaderCompiler-ThirdPartyNotices.txt SPIRV-Cross-LICENSE.txt SPIRV-Tools-LICENSE.txt \
                 SPIRV-Headers-LICENSE.txt; do test -s "$f"; done
        grep -q "V7_9_3" NOTICE.txt && grep -q "LGPL" NOTICE.txt'
    echo "Linux tarball: PASS ($tarball)"
    appimage=$(ls dist/MetalCreator-*-linux-*.AppImage | head -n 1)
    echo "Checking $appimage in a clean ubuntu:24.04 (no FUSE: --appimage-extract-and-run)..."
    docker rm -f "$NAME-clean" >/dev/null 2>&1 || true
    docker run --rm --name "$NAME-clean" -e SDL_VIDEO_DRIVER=offscreen -v "$REPO/dist":/dist:ro ubuntu:24.04 bash -ec '
        set -o pipefail
        test ! -e /opt/occt && test ! -e /work && test ! -e /dev/fuse
        cp /dist/'"$(basename "$appimage")"' /tmp/MetalCreator.AppImage && chmod +x /tmp/MetalCreator.AppImage
        cd /tmp
        ./MetalCreator.AppImage --appimage-extract-and-run --version
        ./MetalCreator.AppImage --appimage-extract-and-run --self-test | tee /tmp/self.txt
        grep -q "^ok   implicit compiler: .*libSDL3_shadercross" /tmp/self.txt
        LD_DEBUG=libs ./MetalCreator.AppImage --appimage-extract-and-run --self-test >/dev/null 2>/tmp/ld-compiler.txt
        grep -q "calling init: .*/usr/metalcreator/lib/libdxcompiler.so" /tmp/ld-compiler.txt
        if grep -q /opt/shadercross /tmp/ld-compiler.txt; then echo "the loader searched /opt/shadercross" >&2; exit 1; fi
        LD_DEBUG=libs ./MetalCreator.AppImage --appimage-extract-and-run --version >/dev/null 2>/tmp/ld.txt
        grep -q "RUNPATH from file .*/usr/metalcreator/MetalCreator" /tmp/ld.txt
        if grep -q /opt/occt /tmp/ld.txt; then echo "the loader searched /opt/occt" >&2; exit 1; fi
        ./MetalCreator.AppImage --appimage-extract "usr/metalcreator/share/mime/packages/*.xml" >/dev/null
        ./MetalCreator.AppImage --appimage-extract "usr/metalcreator/MetalUIAppShaders/*" >/dev/null
        test -s squashfs-root/usr/metalcreator/MetalUIAppShaders/mesh.vert.spv
        test -f squashfs-root/usr/metalcreator/share/mime/packages/com.metalcreator.MetalCreator.xml
        ./MetalCreator.AppImage --appimage-extract "usr/metalcreator/share/doc/metalcreator/*" >/dev/null
        cd squashfs-root/usr/metalcreator/share/doc/metalcreator
        for f in NOTICE.txt LICENSE_LGPL_21.txt OCCT_LGPL_EXCEPTION.txt SDL3-LICENSE.txt Swift-LICENSE.txt SDL3_shadercross-LICENSE.txt \
                 DirectXShaderCompiler-LICENSE.TXT DirectXShaderCompiler-ThirdPartyNotices.txt SPIRV-Cross-LICENSE.txt SPIRV-Tools-LICENSE.txt \
                 SPIRV-Headers-LICENSE.txt AppImage-runtime/type2-runtime-LICENSE.txt AppImage-runtime/libfuse-LGPL2.txt AppImage-runtime/squashfuse-LICENSE.txt \
                 AppImage-runtime/zstd-LICENSE.txt; do test -s "$f"; done
        grep -q "type2-runtime" NOTICE.txt'
    echo "Linux AppImage: PASS ($appimage)"
}

do_test() {
    local status=0 quoted=""
    # printf %q keeps a filter like 'A|B' one word through the container's shell.
    if [ "${#TEST_ARGS[@]}" -gt 0 ]; then printf -v quoted ' %q' "${TEST_ARGS[@]}"; fi
    compile_kernels || { echo "Linux: FAIL (the generated kernels did not compile; see above)" >&2; return 1; }
    in_container "swift test --scratch-path /build$quoted" 2>&1 | tee "$LOG" || status=$?
    local clean runs tests
    clean=$(sed $'s/\x1b\\[[0-9;]*m//g' "$LOG")
    runs=$(grep -c "Test run with" <<<"$clean" || true)
    tests=$({ grep "Test run with" <<<"$clean" || true; } | sed -E 's/.*Test run with ([0-9]+) tests.*/\1/' | awk '{ total += $1 } END { print total + 0 }')
    # A filtered run has no fixed number of "Test run with" lines,
    # but it must have run something: a filter that matches nothing, or a crash before any run line, is a failure.
    if [ "${#TEST_ARGS[@]}" -gt 0 ]; then
        EXPECTED_TEST_RUNS=$runs
        [ "$runs" -ge 1 ] || status=1
    fi
    if [ "$status" -ne 0 ] || grep -qE "recorded an issue|failed after" <<<"$clean" || [ "$runs" -ne "$EXPECTED_TEST_RUNS" ]; then
        echo "Linux: FAIL (exit $status, $runs of $EXPECTED_TEST_RUNS 'Test run with' lines; log: $LOG)" >&2
        return 1
    fi
    echo "Linux: PASS ($runs 'Test run with' lines, ${tests:-0} tests; log: $LOG)"
}

do_acceptance() {
    local status=0 clean runs
    DOCKER_EXTRA="-e METALCREATOR_ACCEPTANCE=1 ${DOCKER_EXTRA:-}" in_container "swift test --scratch-path /build --filter KnurledHandleAcceptanceTests" 2>&1 | tee "$LOG" || status=$?
    clean=$(sed $'s/\x1b\\[[0-9;]*m//g' "$LOG")
    runs=$(grep -c "Test run with" <<<"$clean" || true)
    # The run line counts the bench-gated full handle too ("2 tests"), so the proof that the small one ran is its own "passed" line.
    if [ "$status" -ne 0 ] || grep -qE "recorded an issue|failed after" <<<"$clean" || [ "$runs" -ne 1 ] \
        || ! grep -qE "Test theSmallKnurledHandleExportsAsTheSpecAsks\(\) passed" <<<"$clean"; then
        echo "Linux acceptance: FAIL (exit $status, $runs of 1 'Test run with' lines, or the small handle did not pass; log: $LOG)" >&2
        return 1
    fi
    echo "Linux acceptance: PASS (the small knurled handle passed; log: $LOG)"
}

case $step in
    build) do_build ;;
    test) do_test ;;
    acceptance) do_acceptance ;;
    smoke) do_smoke ;;
    kernels) compile_kernels ;;
    package) do_package ;;
    all) do_build && do_test && do_smoke ;;
    *) echo "usage: scripts/linux-test.sh [build|test|acceptance|smoke|package|kernels|all|clean]" >&2; exit 64 ;;
esac
