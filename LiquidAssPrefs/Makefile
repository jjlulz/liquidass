include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = LiquidAssPrefs

LG_PACKAGE_VERSION := $(shell sed -n 's/^Version: //p' ../control | head -n 1)

PREF_LOCAL_FILES := $(wildcard *.m)
PREF_SHARED_FILES := ../Shared/LGSharedSupport.m ../Shared/LGLiveBackdropView.m ../Shared/LGFramework.m ../Shared/LGMetalGlass.m
ifeq ($(LG_PLATFORM),ios12)
# UIKit compatibility stand-ins; compiles to nothing on other platforms. The bundle already
# defines LGLocalized itself, so that half of the shim stays out of this link.
PREF_SHARED_FILES += ../Shared/LGIOS12Shim.m
endif
LiquidAssPrefs_FILES = $(PREF_LOCAL_FILES) $(PREF_SHARED_FILES)
LiquidAssPrefs_FRAMEWORKS = UIKit QuartzCore CoreText CoreGraphics CoreMotion
LiquidAssPrefs_INSTALL_PATH = /Library/PreferenceBundles
LiquidAssPrefs_CFLAGS = -fobjc-arc -I../Shared -DLG_PACKAGE_VERSION=@\"$(LG_PACKAGE_VERSION)\"
ifeq ($(LG_PLATFORM),ios12)
# the bundle relies on these flags directly, so pass them rather than trusting the global flags
LiquidAssPrefs_CFLAGS += -DLG_IOS12_SHIM_SKIP_LOCALIZED -DLG_IOS12_PORT=1
endif
ifeq ($(THEOS_TARGET_NAME),iphone_simulator)
LiquidAssPrefs_LDFLAGS += -undefined dynamic_lookup
else
LiquidAssPrefs_PRIVATE_FRAMEWORKS = Preferences
endif
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
LiquidAssPrefs_LIBRARIES += roothide
endif
LiquidAssPrefs_RESOURCE_FILES = ../changelogs

include $(THEOS_MAKE_PATH)/bundle.mk

after-stage::
	mkdir -p $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences
	cp Resources/entry.plist $(THEOS_STAGING_DIR)/Library/PreferenceLoader/Preferences/LiquidAssPrefs.plist
	ldid -S $(THEOS_STAGING_DIR)/Library/PreferenceBundles/LiquidAssPrefs.bundle/LiquidAssPrefs
