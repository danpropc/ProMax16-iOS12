TARGET := iphone:clang:latest:12.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = ProMax16Prefs

ProMax16Prefs_FILES = PM16RootListController.m
ProMax16Prefs_FRAMEWORKS = UIKit
ProMax16Prefs_PRIVATE_FRAMEWORKS = Preferences
ProMax16Prefs_INSTALL_PATH = /Library/PreferenceBundles
ProMax16Prefs_CFLAGS = -fobjc-arc -Wno-deprecated-declarations

include $(THEOS_MAKE_PATH)/bundle.mk
