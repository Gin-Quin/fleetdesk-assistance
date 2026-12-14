#!/bin/bash
# Apple Silicon only. Keep simulator libraries separate from the device build.
set -euo pipefail
cd "$(dirname "$0")/../.."
: "${FLEETDESK_RENDEZVOUS_SERVER:?Missing FleetDesk server}"
: "${FLEETDESK_RS_PUB_KEY:?Missing FleetDesk public key}"
: "${VCPKG_ROOT:?Missing vcpkg checkout}"
export IPHONEOS_DEPLOYMENT_TARGET=15.0
sim="$PWD/target/ios-simulator"
triplet=arm64-ios-simulator-release
"$VCPKG_ROOT/vcpkg" install --classic --triplet "$triplet" \
  --overlay-ports="$PWD/res/vcpkg" --x-install-root="$sim/installed" \
  aom libvpx libyuv opus
# The Rust build scripts use arm64-ios for both Apple targets. libsodium-sys
# does not recognise aarch64-apple-ios-sim, so supply its library directly.
export VCPKG_ROOT="$sim"
ln -sfn "$triplet" "$sim/installed/arm64-ios"
if [[ ! -f "$sim/sodium/lib/libsodium.a" ]]; then
  manifest=$(cargo metadata --locked --format-version 1 --filter-platform aarch64-apple-ios-sim |
    jq -er '.packages[] | select(.name == "libsodium-sys") | .manifest_path')
  sodium="$(dirname "$manifest")/libsodium"
  mkdir -p "$sim/sodium-build"
  (
    cd "$sim/sodium-build"
    export CC="xcrun --sdk iphonesimulator clang -target arm64-apple-ios15.0-simulator"
    "$sodium/configure" --prefix="$sim/sodium" --host=aarch64-apple-darwin \
      --build="$("$sodium/build-aux/config.guess")" --disable-shared --enable-static --disable-pie
    make -j4 install
  )
fi
# The pinned CoreAudio bindings forward the Rust triple verbatim to Clang.
export BINDGEN_EXTRA_CLANG_ARGS="--target=arm64-apple-ios15.0-simulator -isysroot $(xcrun --sdk iphonesimulator --show-sdk-path)"
# The host build script also uses sodium. Only override the simulator target.
cargo build --locked --release --features flutter --target aarch64-apple-ios-sim --lib \
  --config 'target.aarch64-apple-ios-sim.sodium.rustc-link-lib=["static=sodium"]' \
  --config "target.aarch64-apple-ios-sim.sodium.rustc-link-search=['native=$sim/sodium/lib']"
cd flutter
flutter build ios --simulator --debug
