include tools/skip-xcrun.mk

LG_TOOLCHAIN ?= modern
ifeq ($(LG_TOOLCHAIN),legacy)
  export DEVELOPER_DIR := /Applications/Xcode-11.7.app/Contents/Developer
endif
export THEOS_OBJ_DIR_NAME ?= obj/$(LG_TOOLCHAIN)
export THEOS_STAGING_DIR_NAME ?= _/$(LG_TOOLCHAIN)
export THEOS_PACKAGE_DIR_NAME ?= packages/$(LG_TOOLCHAIN)
export TARGET := iphone:clang:16.5:$(if $(filter legacy,$(LG_TOOLCHAIN)),13.0,14.0)
export ARCHS 			:= arm64 arm64e
export USE_DEPS 		:= 1
THEOS_PACKAGE_SCHEME	?= rootless

# iOS 12 port (LG_PLATFORM=ios12): rootful arm64 only, 12.0 deployment target.
# iOS 12 devices are all arm64 (no arm64e) and every iOS 12 jailbreak is rootful,
# so the rootless/roothide schemes and the arm64e slice do not apply here.
LG_PLATFORM ?= default
# subprojects branch on this too, and a plain ?= assignment does not reach them
export LG_PLATFORM
ifeq ($(LG_PLATFORM),ios12)
  export TARGET := iphone:clang:16.5:12.0
  export ARCHS  := arm64
  export THEOS_PACKAGE_SCHEME :=
  export LG_TOOLCHAIN := ios12
  export THEOS_OBJ_DIR_NAME ?= obj/ios12
  export THEOS_STAGING_DIR_NAME ?= _/ios12
  export THEOS_PACKAGE_DIR_NAME ?= packages/ios12
  # no third-party dev dependencies are needed once libSandy/backboardd are gone
  export USE_DEPS := 0
  # the port targets iOS 12 APIs only; newer-API references are either @available
  # guarded or dead code on 12, so the availability warnings are just noise here.
  # LG_AUDIT_AVAILABILITY=1 flips them back on to list everything that would need a
  # stand-in at runtime, which is how the compatibility layer gets its work list.
  ifeq ($(LG_AUDIT_AVAILABILITY),1)
  export ADDITIONAL_CFLAGS += -Wunguarded-availability -Wunguarded-availability-new -Wno-deprecated-declarations -DLG_IOS12_PORT=1
  export ADDITIONAL_CCFLAGS += -Wunguarded-availability -Wunguarded-availability-new -Wno-deprecated-declarations -DLG_IOS12_PORT=1
  else
  export ADDITIONAL_CFLAGS += -Wno-unguarded-availability -Wno-unguarded-availability-new -Wno-deprecated-declarations -DLG_IOS12_PORT=1
  export ADDITIONAL_CCFLAGS += -Wno-unguarded-availability -Wno-unguarded-availability-new -Wno-deprecated-declarations -DLG_IOS12_PORT=1
  endif
endif

ifndef UNAME_S
  export UNAME_S := $(shell uname -s)
endif

ifeq ($(UNAME_S),Darwin)
  ifndef CLANG_BIN
    export CLANG_BIN   := $(shell xcrun -f clang)
    export CLANGXX_BIN := $(shell xcrun -f clang++)
  endif
  ifeq ($(LG_TOOLCHAIN),modern)
    ifneq ($(findstring /Xcode-11.7.app/,$(CLANGXX_BIN)),)
      $(error Modern builds require Xcode 12 or newer)
    endif
  endif
else
  CLANG_BIN   ?= $(shell command -v clang 2>/dev/null)
  CLANGXX_BIN ?= $(shell command -v clang++ 2>/dev/null)
endif

ifeq ($(LG_TOOLCHAIN),legacy)
  export ADDITIONAL_CFLAGS += '-DNS_FORMAT_ARGUMENT(index)=' -D_Nullable_result=_Nullable
  export ADDITIONAL_CCFLAGS += -nostdinc++ -isystem $(abspath $(dir $(CLANGXX_BIN))/../include/c++/v1)
endif

ifndef CCACHE
  export CCACHE := $(shell command -v ccache 2>/dev/null)
endif

ifneq ($(CLANG_BIN),)
  export TARGET_CC  := $(strip $(CCACHE) $(CLANG_BIN))
endif
ifneq ($(CLANGXX_BIN),)
  export TARGET_CXX := $(strip $(CCACHE) $(CLANGXX_BIN))
endif

INSTALL_TARGET_PROCESSES = backboardd SpringBoard chronod WidgetRenderer-Default WidgetRenderer-CarPlay assistivetouchd
ifeq ($(LG_PLATFORM),ios12)
# no render-server component and no widget renderers in the iOS 12 port
INSTALL_TARGET_PROCESSES = SpringBoard
endif
include $(THEOS)/makefiles/common.mk

TWEAK_NAME = liquidass

ifeq ($(LG_PLATFORM),ios12)
# the clock/poster editor stack is iOS 16 only and LGClockEditorField links libSandy, so the
# clock sources and the clock-only glass view are left out of the port
liquidass_FILES     = $(abspath Tweak.x) \
                      $(wildcard Hooks/*.x) \
                      $(wildcard LiquidAssPrefs/LGPrefsLiquid*.m) $(abspath LiquidAssPrefs/LGDiagnosticsExport.m) \
                      $(filter-out %LGClockGlassView.m,$(wildcard Shared/*.[xm]))
else
liquidass_FILES     = $(abspath Tweak.x) \
                      $(wildcard Hooks/*.x) $(wildcard Hooks/Clock/*.x) $(wildcard Hooks/Clock/*.m) \
                      $(wildcard LiquidAssPrefs/LGPrefsLiquid*.m) $(abspath LiquidAssPrefs/LGDiagnosticsExport.m) \
                      $(wildcard Shared/*.[xm]) $(abspath Shared/LGClockEditorField.mm)
endif
liquidass_CFLAGS    = -fobjc-arc -DLG_PACKAGE_VERSION=@\"$(shell sed -n 's/^Version: //p' control | head -n 1)\"
liquidass_CCFLAGS   = -std=c++17
liquidass_USE_MODULES = 0
liquidass_FRAMEWORKS = UIKit QuartzCore CoreText CoreGraphics CoreMotion
ifeq ($(THEOS_PACKAGE_SCHEME),roothide)
liquidass_LIBRARIES += roothide
endif


include $(THEOS)/makefiles/tweak.mk
ifeq ($(LG_PLATFORM),ios12)
# LiquidAssSettings re-skins the Settings app (iOS 18 era) and LiquidAssRWB removes
# iOS 14+ widget backgrounds: neither has a counterpart on iOS 12
SUBPROJECTS += LiquidAssPrefs
else
SUBPROJECTS += LiquidAssRWB LiquidAssPrefs LiquidAssSettings
endif
include $(THEOS_MAKE_PATH)/aggregate.mk


LG_BACKBOARDD_VENDOR := vendor/LiquidAssBackboardd
LG_BACKBOARDD_VARIANT := $(LG_TOOLCHAIN)
ifneq (,$(findstring simulator,$(TARGET)))
LG_BACKBOARDD_VARIANT := simulator
endif

after-stage::
ifeq ($(LG_PLATFORM),ios12)
# The refraction renderer is a prebuilt iOS 13+ backboardd dylib; the iOS 12 port
# renders with blur/tint/rim instead, so nothing is injected into backboardd.
	@mkdir -p $(THEOS_STAGING_DIR)/usr/include/LiquidAss
	@cp Shared/LGLiquidGlass.h $(THEOS_STAGING_DIR)/usr/include/LiquidAss/
# The Metal glass renderer ships inside the preference bundle: a prebuilt Swift dylib
# plus the shader sources it compiles on the device. The tweak loads it by path.
	@mkdir -p $(THEOS_STAGING_DIR)/Library/PreferenceBundles/LiquidAssPrefs.bundle/LGK
	@cp vendor/LiquidGlassKit/LGKCore.dylib vendor/LiquidGlassKit/LiquidGlassVertex.metal \
		vendor/LiquidGlassKit/LiquidGlassFragment.metal \
		$(THEOS_STAGING_DIR)/Library/PreferenceBundles/LiquidAssPrefs.bundle/LGK/
else
	@test -f $(LG_BACKBOARDD_VENDOR)/$(LG_BACKBOARDD_VARIANT)/LiquidAssBackboardd.dylib || \
		( echo "missing prebuilt backboardd for $(LG_BACKBOARDD_VARIANT)" >&2; exit 1 )
	@mkdir -p $(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries
	@cp $(LG_BACKBOARDD_VENDOR)/$(LG_BACKBOARDD_VARIANT)/LiquidAssBackboardd.dylib $(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/LiquidAssBackboardd.dylib
	@cp $(LG_BACKBOARDD_VENDOR)/LiquidAssBackboardd.plist $(THEOS_STAGING_DIR)/Library/MobileSubstrate/DynamicLibraries/LiquidAssBackboardd.plist
	@mkdir -p $(THEOS_STAGING_DIR)/usr/include/LiquidAss
	@cp Shared/LGLiquidGlass.h $(THEOS_STAGING_DIR)/usr/include/LiquidAss/
endif
