THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64 arm64e
TARGET := iphone:clang:latest:15.0

INSTALL_TARGET_PROCESSES = InCallService

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LockDecline17

LockDecline17_FILES = Tweak.x
LockDecline17_CFLAGS = -fobjc-arc -Wall
LockDecline17_FRAMEWORKS = UIKit QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk
