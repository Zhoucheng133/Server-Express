#!/usr/bin/env bash
# Run from any working directory. Compatible with macOS Bash 3.2 and Git Bash.
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
cd "$root"
host=$(uname -s)
case "$host" in
  Darwin) native=macos; ndk_host=darwin ;;
  Linux) native=linux; ndk_host=linux ;;
  MINGW*|MSYS*|CYGWIN*) native=windows; ndk_host=windows ;;
  *) echo "Unsupported host: $host" >&2; exit 1 ;;
esac

usage() {
  echo "Usage: $0 [macos ios android windows linux ...] | --untrack"
}
if [[ $# == 0 ]]; then set -- "$native"; fi
case "$1" in
  --help|-h) usage; exit 0 ;;
  --untrack)
    if [[ $# != 1 ]]; then usage; exit 2; fi
    exec git rm -r --cached --ignore-unmatch -- '*.so' '*.so.*' '*.dll' '*.dylib' '*.a' '*.xcframework/*'
    ;;
esac
for target in "$@"; do
  case "$target" in
    macos|ios|android|windows|linux) ;;
    *) usage >&2; exit 2 ;;
  esac
done
if [[ ! -f core/transfer_api.go ]]; then
  echo "Initialize the core submodule with the task API before building." >&2
  exit 1
fi

android_compiler() {
  local sdk ndk cc
  sdk=${ANDROID_SDK_ROOT:-${ANDROID_HOME:-"$HOME/Android/Sdk"}}
  if [[ $native == macos && -z ${ANDROID_SDK_ROOT:-} && -z ${ANDROID_HOME:-} ]]; then
    sdk="$HOME/Library/Android/sdk"
  fi
  ndk=${ANDROID_NDK_HOME:-${NDK_PATH:-}}
  if [[ -z $ndk && -d "$sdk/ndk" ]]; then
    ndk=$(cd "$sdk/ndk" && printf '%s\n' [0-9]*/ | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
    ndk="$sdk/ndk/${ndk%/}"
  fi
  cc="$ndk/toolchains/llvm/prebuilt/$ndk_host-x86_64/bin/aarch64-linux-android24-clang"
  if [[ $native == windows ]]; then cc="$cc.cmd"; fi
  if [[ ! -f $cc ]]; then echo "Set ANDROID_NDK_HOME to the Android NDK." >&2; return 1; fi
  printf '%s\n' "$cc"
}

build_target() (
  cd "$root/core"
  local target=$1 dest src stage
  export CGO_ENABLED=1
  case "$target" in
    macos) export GOOS=darwin; dest=macos/core.dylib ;;
    linux) export GOOS=linux; dest=linux/core.so ;;
    windows)
      export GOOS=windows GOARCH=amd64
      if [[ $native == windows ]]; then
        export CC=${MINGW_CC:-gcc}
      else
        export CC=${MINGW_CC:-x86_64-w64-mingw32-gcc}
      fi
      ;;
    android)
      export GOOS=android GOARCH=arm64
      CC=$(android_compiler)
      export CC
      dest=android/app/src/main/jniLibs/arm64-v8a/core.so
      ;;
    ios) dest=ios/core.xcframework ;;
  esac
  if [[ $target == windows ]]; then dest=windows/core.dll; fi
  echo "Building $target"
  src="$PWD/build/$target/${dest##*/}"
  mkdir -p "$(dirname "$src")"
  if [[ $target == ios ]]; then
    bash build_ios.sh
    test -f "$src/Info.plist"
  else
    go build -buildmode=c-shared -ldflags="-s -w" -o "$src" .
  fi
  dest="$root/$dest"
  mkdir -p "$(dirname "$dest")"
  stage=$(mktemp -d "$(dirname "$dest")/.core.XXXXXX")
  trap 'if [[ -e "$stage/old" && ! -e "$dest" ]]; then mv "$stage/old" "$dest"; fi; rm -rf "$stage"' EXIT
  cp -R "$src" "$stage/new"
  if [[ -d "$dest" ]]; then mv "$dest" "$stage/old"; fi
  mv -f "$stage/new" "$dest"
  echo "Installed $dest"
)

for target in "$@"; do build_target "$target"; done
