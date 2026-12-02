#!/usr/bin/env bash
# Render Formula/cron-rs-web.rb for dickwu/homebrew-tap from a published
# GitHub release: every platform asset is downloaded and hashed, so the
# formula can never point at a missing asset or carry a stale sha256.
#
# Usage: scripts/update-tap.sh <version-without-v> <tap-dir>
#   e.g. scripts/update-tap.sh 0.1.8 ../homebrew-tap
# Used by .github/workflows/release.yml (update-homebrew job); also safe to
# run locally, it only writes <tap-dir>/Formula/cron-rs-web.rb.
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: scripts/update-tap.sh <version-without-v> <tap-dir>" >&2
  exit 1
fi

VERSION=$1
TAP_DIR=$2
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Version must be X.Y.Z without a leading v (got '$VERSION')" >&2
  exit 1
fi

BASE_URL="${CRON_RS_WEB_RELEASE_BASE_URL:-https://github.com/dickwu/cron-rs-web/releases/download}/v$VERSION"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

checksum() {
  local target=$1 file hex
  file="$WORK/cron-rs-web-$target.tar.gz"
  if ! curl -fsSL --retry 3 --retry-delay 2 -o "$file" "$BASE_URL/cron-rs-web-$target.tar.gz"; then
    echo "Cannot download $BASE_URL/cron-rs-web-$target.tar.gz" >&2
    return 1
  fi
  # The formula installs this binary; refuse an archive without it.
  if ! tar -tzf "$file" | grep -qx 'cron-rs-web-server'; then
    echo "cron-rs-web-$target.tar.gz does not contain cron-rs-web-server" >&2
    return 1
  fi
  hex=$(sha256_of "$file")
  if [[ ! "$hex" =~ ^[[:xdigit:]]{64}$ ]]; then
    echo "Invalid SHA-256 for $target" >&2
    return 1
  fi
  printf '%s' "$hex"
}

MACOS_ARM_SHA=$(checksum aarch64-apple-darwin)
MACOS_INTEL_SHA=$(checksum x86_64-apple-darwin)
LINUX_ARM_SHA=$(checksum aarch64-unknown-linux-gnu)
LINUX_INTEL_SHA=$(checksum x86_64-unknown-linux-gnu)

mkdir -p "$TAP_DIR/Formula"
cat > "$TAP_DIR/Formula/cron-rs-web.rb" <<EOF
class CronRsWeb < Formula
  desc "Web dashboard for cron-rs — single binary with embedded Next.js UI"
  homepage "https://github.com/dickwu/cron-rs-web"
  version "$VERSION"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/dickwu/cron-rs-web/releases/download/v#{version}/cron-rs-web-aarch64-apple-darwin.tar.gz"
      sha256 "$MACOS_ARM_SHA"
    end

    on_intel do
      url "https://github.com/dickwu/cron-rs-web/releases/download/v#{version}/cron-rs-web-x86_64-apple-darwin.tar.gz"
      sha256 "$MACOS_INTEL_SHA"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dickwu/cron-rs-web/releases/download/v#{version}/cron-rs-web-aarch64-unknown-linux-gnu.tar.gz"
      sha256 "$LINUX_ARM_SHA"
    end

    on_intel do
      url "https://github.com/dickwu/cron-rs-web/releases/download/v#{version}/cron-rs-web-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "$LINUX_INTEL_SHA"
    end
  end

  def install
    bin.install "cron-rs-web-server"
  end

  def caveats
    <<~EOS
      cron-rs-web is the dashboard for a running cron-rs daemon
      (https://github.com/dickwu/cron-rs/releases):
        cron-rs init && cron-rs daemon

      Then start the web dashboard:
        cron-rs-web-server
        # Open http://localhost:3000
    EOS
  end

  test do
    assert_match "cron-rs", shell_output("#{bin}/cron-rs-web-server --help")
  end
end
EOF
echo "Wrote $TAP_DIR/Formula/cron-rs-web.rb for $VERSION"
