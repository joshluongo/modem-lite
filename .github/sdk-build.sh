#!/bin/bash
# Build luci-app-modem-lite inside an openwrt/sdk container.
#
# The repository is mounted at /feed and the built .apk is copied to
# /artifacts. This mirrors what openwrt/gh-action-sdk does, except that it does
# not run the image's setup.sh: the release images already contain the SDK,
# and setup.sh would download the same 286 MB tarball again from a mirror.
#
#   docker run --rm --platform linux/amd64 -v "$PWD:/feed:ro" \
#     -v "$PWD/artifacts:/artifacts" -v "$PWD/.github/sdk-build.sh:/build.sh:ro" \
#     --entrypoint /build.sh openwrt/sdk:x86_64-25.12.6
set -eu

PKG=luci-app-modem-lite
FEEDNAME=modemlite

cd /builder

# The SDK pins each feed to a commit; only the git host changes, as GitHub
# mirrors are faster and more reliable from CI than git.openwrt.org.
sed \
	-e 's,https://git.openwrt.org/feed/,https://github.com/openwrt/,' \
	-e 's,https://git.openwrt.org/openwrt/,https://github.com/openwrt/,' \
	-e 's,https://git.openwrt.org/project/,https://github.com/openwrt/,' \
	feeds.conf.default > feeds.conf
echo "src-link $FEEDNAME /feed" >> feeds.conf

# base: uclient-fetch, ca-bundle. packages: sms-tool. luci: luci-base, luci.mk.
./scripts/feeds update base packages luci "$FEEDNAME"
./scripts/feeds install -p "$FEEDNAME" "$PKG"
make defconfig

make "package/$PKG/compile" V=s -j "$(nproc)"

cp "bin/packages/"*"/$FEEDNAME/$PKG"*.apk /artifacts/
ls -l /artifacts
