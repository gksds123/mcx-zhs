# theos build — for Linux/WSL (no Mac). Install theos first: https://theos.dev
# Produces .theos/obj/libmcx.dylib  (rename to mcx.dylib for injection).
# NOTE: this is a plain dylib, NOT a Substrate tweak — it is injected into the
# app via Sideloadly/eSign, which also rewrites the load path on injection.
TARGET := iphone:clang:latest:15.0
ARCHS := arm64

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = mcx
mcx_FILES = src/entry.mm src/features.mm src/overlay.mm
mcx_CFLAGS = -fobjc-arc -std=c++17 -Wno-deprecated-declarations
mcx_FRAMEWORKS = UIKit Foundation
mcx_LDFLAGS = -install_name @executable_path/Frameworks/mcx.dylib

include $(THEOS_MAKE_PATH)/library.mk
