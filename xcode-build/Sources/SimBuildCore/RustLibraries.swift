import Foundation

/// Libraries in Rust that a package only gives out compiled for Apple's systems, and that are built here from their public source.
/// It takes some minutes, once for each version, and needs Rust (`cargo`).
struct RustLibrary: Equatable {
    /// The package target, which is also the module's name.
    var name: String
    /// When the version was made, as `20261230050353`, or the version of a release, as `164.0`.
    var version: String

    /// Mozilla's components for bookmarks, history, logins, search and sync, in Firefox and Focus.
    init?(target name: String, address: String) {
        guard ["MozillaRustComponents", "FocusRustComponents"].contains(name),
              let found = address.firstMatch(of: #/application-services\.v2\.swift\.\d+\.(\d{14}|\d+(?:\.\d+)*)/|/pub/app-services/releases/(\d+(?:\.\d+)+)/#) else { return nil }
        self.name = name
        version = String(found.1 ?? found.2 ?? "")
    }

    /// Kept between builds, because nothing in it depends on the app.
    var folder: String {
        let environment = ProcessInfo.processInfo.environment
        let cache = environment["XDG_CACHE_HOME"].flatMap { $0.hasPrefix("/") ? $0 : nil } ?? NSHomeDirectory().appending(path: ".cache")
        return cache.appending(path: "tapsim/rust/\(name)-\(version)")
    }
    var library: String { folder.appending(path: "lib\(name).so") }
    var headers: String { folder.appending(path: "include") }
    var moduleMap: String { headers.appending(path: "module.modulemap") }

    func build() throws {
        if Files.exists(library), Files.exists(moduleMap) { return }
        let tools = ["cargo", "git", "ninja", "python3", "cc", "patch", "perl", "make", "curl"].filter { (try? runProcess(["sh", "-c", "command -v \"$0\" || [ -x \"$HOME/.cargo/bin/$0\" ]", $0]).status) != 0 }
        guard tools.isEmpty else {
            throw SimBuildError("\(name) is a library in Rust that is built from its source here, which needs \(tools.joined(separator: ", ")). \(tools.contains("cargo") ? "Rust comes from https://rustup.rs. " : "")Or build it yourself: see SIM_LIBRARIES in xcode-build/README.md")
        }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let log = folder.appending(path: "build.log")
        print("Building \(name) from github.com/mozilla/application-services, 5 to 15 minutes the first time. Output: \(log)")
        let result = try runProcess(["bash", "-c", Self.script + "\n", "bash", name, version, folder, log])
        guard result.status == 0, Files.exists(library) else {
            let end = (readText(log) ?? "").split(separator: "\n").suffix(15).joined(separator: "\n")
            throw SimBuildError("\(name) could not be built:\n\(end)\nThe whole output is in \(log)")
        }
    }

    /// The source is only changed in the copy that is built: the library's own way to the network is made for Apple's systems and Android.
    private static let script = #"""
        name=$1 version=$2 folder=$3 log=$4
        exec > "$log" 2>&1
        set -euxo pipefail
        export PATH=$PATH:$HOME/.cargo/bin GIT_TERMINAL_PROMPT=0
        work=$folder/work; rm -rf "$work"; mkdir -p "$work"; cd "$work"

        # A version of every night is the newest source of that time. The others have a tag.
        if [ ${#version} = 14 ]; then
          time="${version:0:4}-${version:4:2}-${version:6:2}T${version:8:2}:${version:10:2}:${version:12:2}Z"
          git clone -q --shallow-since="$(date -u -d "${time%T*} 21 days ago" +%F)" https://github.com/mozilla/application-services source
          git -C source checkout -q "$(git -C source rev-list -1 --before="$time" HEAD)"
        else
          git clone -q --depth 1 --branch "v$version" https://github.com/mozilla/application-services source
        fi
        cd source
        crate=megazords/ios-rust; [ "$name" = MozillaRustComponents ] || crate=megazords/ios-rust/focus
        sed -i "s/^\[target.'cfg(target_vendor = \"apple\")'.dependencies\]/[target.'cfg(unix)'.dependencies]/" $crate/Cargo.toml
        sed -i 's/#\[cfg(target_vendor = "apple")\]/#[cfg(unix)]/' $crate/src/lib.rs

        # NSS, Mozilla's cryptography, with the project's own script. If its download isn't reachable, from the same version on GitHub.
        python3 -m venv "$work/python"; "$work/python/bin/pip" install -q gyp-next
        export mirror="$work/mirror"; mkdir "$mirror"
        curl() {
          command curl "$@" && return
          local archive=${!#}; archive=${archive##*/}; [[ $archive =~ ^nss-([0-9.]+)-with-nspr-([0-9.]+)\.tar\.gz$ ]] || return 1
          local nss=${BASH_REMATCH[1]//./_} nspr=${BASH_REMATCH[2]//./_} top=$mirror/nss-${BASH_REMATCH[1]}
          git clone -q --depth 1 -b "NSS_${nss}_RTM" https://github.com/nss-dev/nss "$top/nss"
          git clone -q --depth 1 -b "NSPR_${nspr}_RTM" https://github.com/mozilla/nspr "$top/nspr"
          tar czf "$archive" -C "$mirror" "${top##*/}"; touch "$mirror/used"
        }
        shasum() { if [ -e "$mirror/used" ]; then cat > /dev/null; else command shasum "$@"; fi; }
        export -f curl shasum
        (cd libs; PATH=$work/python/bin:$PATH ./build-all.sh desktop)

        # Without debug information and with less optimization across libraries, which would take several times as long.
        export NSS_DIR=$PWD/libs/desktop/linux-x86-64/nss NSS_STATIC=1 CARGO_PROFILE_RELEASE_LTO=off CARGO_PROFILE_RELEASE_DEBUG=0
        [ -d "$NSS_DIR" ] || NSS_DIR=$(ls -d "$PWD"/libs/desktop/*/nss | head -1)
        export RUSTUP_TOOLCHAIN=${RUSTUP_TOOLCHAIN-$(rustup default 2> /dev/null | cut -d' ' -f1)}; [ -n "$RUSTUP_TOOLCHAIN" ] || unset RUSTUP_TOOLCHAIN
        cargo rustc --manifest-path $crate/Cargo.toml --release --crate-type cdylib
        built=$(ls target/release/libmegazord*.so | head -1)
        names() { cargo run -q --manifest-path tools/uniffi-bindgen-library-mode/Cargo.toml -- -l "$built" swift "$@"; }
        rm -rf "$folder/include"; names --headers "$folder/include"
        names --modulemap "$work" --modulemap-filename module.modulemap --module-name "$name"
        sed 's/^framework module/module/' "$work/module.modulemap" > "$folder/include/module.modulemap"
        cp "$built" "$folder/lib$name.so"
        cd "$folder"; rm -rf "$work"
        """#
}
