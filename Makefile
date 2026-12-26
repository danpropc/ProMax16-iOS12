TARGET := iphone:clang:latest:12.0
ARCHS = arm64
INSTALL_TARGET_PROCESSES = SpringBoard
_THEOS_PLATFORM_DPKG_DEB_COMPRESSION = gzip

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = ProMax16

ProMax16_FILES = src/PM16Prefs.m src/PM16Icons.m src/PM16DynamicIsland.m src/PM16VolumeHUD.m src/Tweak.xm
ProMax16_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-variable -Wno-unused-function
ProMax16_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore AVFoundation AudioToolbox
ProMax16_PRIVATE_FRAMEWORKS = SpringBoardServices

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
