#!/bin/bash
# Builds the island from its source, for working on it and for computers without a ready one.
#   island/build.sh          puts it where the shell looks for it
#   island/build.sh v1.2.3   also names it as the one of that release, in island/release. After the
#                            commit, attach island/empyrean-island to that release on GitHub.
set -e
here=$(dirname "$(readlink -f "$0")")
cd "$here"
# Otherwise the names of your folders end up in the program.
export RUSTFLAGS="--remap-path-prefix=$here=island --remap-path-prefix=${CARGO_HOME:-$HOME/.cargo}=cargo --remap-path-prefix=$(rustc --print sysroot)=rust"
cargo build --release --locked --quiet
install -m 755 target/release/empyrean-island .empyrean-island.new
mv -f .empyrean-island.new empyrean-island # in one step: the old one may be running
echo "Built $(./empyrean-island --version)."
echo "$(cat release) $(sha256sum < empyrean-island | cut -d' ' -f1)" > .built # so that fetch.sh leaves it alone
[ -z "$1" ] || { echo "$1 $(sha256sum < empyrean-island | cut -d' ' -f1)" > release; cat release; }
