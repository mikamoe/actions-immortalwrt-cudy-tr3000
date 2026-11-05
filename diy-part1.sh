#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part1.sh
# Description: OpenWrt DIY script part 1 (Before Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Add feed sources
echo "src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git;main" >> feeds.conf.default
echo "src-git meowx https://github.com/mmwx-group/meowx-openwrt.git;main" >> feeds.conf.default

# Clone custom packages
git clone https://github.com/eamonxg/luci-theme-aurora.git package/luci-theme-aurora
git clone https://github.com/eamonxg/luci-app-aurora-config.git package/luci-app-aurora-config

# Add xmtr as a local package
# xmtr (https://github.com/Alice39s/xmtr) has no OpenWrt src-git feed like
# MeowX; upstream only ships a prebuilt static binary and a signed apk
# repository. Package the official release binary as a local package, so
# CONFIG_PACKAGE_xmtr=y builds it into the firmware and the apk repository
# added below can update it after flashing.
mkdir -p package/xmtr
cat > package/xmtr/Makefile <<'XMTR_MAKEFILE_EOF'
include $(TOPDIR)/rules.mk

PKG_NAME:=xmtr
PKG_VERSION:=0.3.6
PKG_RELEASE:=1

PKG_SOURCE:=xmtr-aarch64-unknown-linux-musl.tar.gz
PKG_SOURCE_URL:=https://github.com/Alice39s/xmtr/releases/download/v$(PKG_VERSION)
PKG_HASH:=8283b52f2831c4eefea5cbbfbd4cbbdc313324f8ff5538b19e7352a740516ab8

PKG_LICENSE:=MIT OR Apache-2.0
PKG_LICENSE_FILES:=LICENSE-MIT LICENSE-APACHE
PKG_MAINTAINER:=Alice39s

include $(INCLUDE_DIR)/package.mk

define Package/xmtr
  SECTION:=net
  CATEGORY:=Network
  TITLE:=xmtr - concurrent traceroute with IPMap visualization
  URL:=https://github.com/Alice39s/xmtr
  DEPENDS:=@TARGET_mediatek_filogic
endef

define Package/xmtr/description
  Trace several targets at once and see every hop on a map.
  Prebuilt static aarch64 musl binary from the upstream release,
  packaged so it can be updated from the official xmtr apk feed.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(TAR) -xzf $(DL_DIR)/$(PKG_SOURCE) -C $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/xmtr/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/xmtr $(1)/usr/bin/xmtr
	$(INSTALL_DIR) $(1)/usr/share/licenses/xmtr
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/LICENSE-MIT $(1)/usr/share/licenses/xmtr/
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/LICENSE-APACHE $(1)/usr/share/licenses/xmtr/
endef

$(eval $(call BuildPackage,xmtr))
XMTR_MAKEFILE_EOF

# Prepare files directory
mkdir -p files/etc/apk/keys
mkdir -p files/etc/apk/repositories.d

# Download nikki release key
wget -O files/etc/apk/keys/nikki.pem https://nikkinikki.pages.dev/public-key.pem

# Download Aurora release key
wget -O files/etc/apk/keys/eamonxg.pem https://openwrt.eamonxg.fun/eamonxg.pem

# Download MeowX release key
wget -O files/etc/apk/keys/meowx.pem https://dl.miaomiaowux.com/meowx/openwrt/public-key.pem

# Download xmtr release key
wget -O files/etc/apk/keys/xmtr-apk.pem https://alice39s.github.io/xmtr/openwrt/xmtr-apk.pem

# Add third-party apk repositories (for updates after flashing)
cat > files/etc/apk/repositories.d/customfeeds.list <<'EOF'
https://nikkinikki.pages.dev/openwrt-25.12/aarch64_cortex-a53/nikki/packages.adb
https://openwrt.eamonxg.fun/snapshots/apk/packages.adb
https://dl.miaomiaowux.com/meowx/openwrt/openwrt-25.12/aarch64_cortex-a53/meowx/packages.adb
https://alice39s.github.io/xmtr/openwrt/25.12/apk/aarch64_cortex-a53/packages.adb
EOF
