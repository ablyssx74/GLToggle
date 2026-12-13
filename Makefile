SHELL := /bin/bash
TARGET = GLToggle
UPDATE_TARGET = GLToggleUpdateHelper
SUMMARY = GLToggle Nvidia\/Mesa Switcher
DESCRIPTION = Toggles Haiku Mesa and Nebula Drivers  
AUTHOR = ablyss
LICENSE = MIT
URLS = https:\/\/github.com\/ablyssx74\/$(TARGET)
REQUIRES = haiku\n    curl\n     
PACKAGER = $(AUTHOR) <$(TARGET)@epluribusunix.net>
VENDOR = epluribusunix.net Project
# The one place a release changes is the VERSION file: the program (and its update check), the package and the
# resource all take it from there.
VERSION := $(shell sed -n 's/.*\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p' VERSION | head -1)
V_MAJOR := $(word 1,$(subst ., ,$(VERSION)))
V_MIDDLE := $(word 2,$(subst ., ,$(VERSION)))
V_MINOR := $(word 3,$(subst ., ,$(VERSION)))
REVISION = 1
PACKAGE_DIR := build/package
CXX = g++
CXXFLAGS = -std=c++17 -O3 -Wall
CXXFLAGS += -DAPP_LOCAL_VERSION=\"$(VERSION)\"
INCLUDES = -I/boot/system/develop/headers/private/shared
ARCH = x86_64

GUI_SRCS = $(TARGET).cpp
GUI_OBJS = $(GUI_SRCS:.cpp=.o)

HAS_RDEF := $(shell [ -f $(TARGET).rdef ] && echo yes || echo no)
ifeq ($(HAS_RDEF), yes)
    GUI_RSRCS = $(TARGET).rsrc
else
    GUI_RSRCS = 
endif


LIBS =  -lbe -lshared -lcurl


.PHONY: all clean 

all: $(TARGET)


$(TARGET): $(GUI_OBJS) $(GUI_RSRCS)
	$(CXX) $(CXXFLAGS) $(INCLUDES) -o $(TARGET) $(GUI_OBJS) $(LIBS) 
ifeq ($(HAS_RDEF), yes)
	xres -o $(TARGET) $(GUI_RSRCS)
endif
	mimeset -f $(TARGET)

# The resource has its version fields filled in from VERSION
%.rsrc: %.rdef VERSION
	sed -e 's/@V_MAJOR@/$(V_MAJOR)/' -e 's/@V_MIDDLE@/$(V_MIDDLE)/' -e 's/@V_MINOR@/$(V_MINOR)/' -e 's/@VERSION@/$(VERSION)/' $< > $*.version.rdef
	rc -o $@ $*.version.rdef

# The version is compiled in: a new VERSION means a new build of the file that shows it
GLToggle.o: VERSION

%.o: %.cpp
	$(CXX) $(CXXFLAGS) $(INCLUDES) -c $< -o $@

# The download window for a newer version (started by GLToggle a few seconds after it opens)
$(UPDATE_TARGET): update_helper.cpp update_helper.rdef
	$(CXX) -std=c++17 -O2 -Wall -I/boot/system/develop/headers/private/interface \
		-I/boot/system/develop/headers/private/shared -o $(UPDATE_TARGET) update_helper.cpp -lbe -lshared -lcurl
	rc -o update_helper.rsrc update_helper.rdef
	xres -o $(UPDATE_TARGET) update_helper.rsrc
	mimeset -f $(UPDATE_TARGET)

clean:
	rm -f *.o *.rsrc *.version.rdef *.hpkg $(TARGET) $(UPDATE_TARGET)
	rm -rf build


release: all $(UPDATE_TARGET)
	@[ -n "$(PACKAGE_DIR)" ] || { echo "PACKAGE_DIR is undefined"; exit 1; }
	rm -rf "./$(PACKAGE_DIR)"
	mkdir -p $(PACKAGE_DIR)
	sed -e 's/$$(TARGET)/$(TARGET)/g' -e 's/$$(REVISION)/$(REVISION)/g' -e 's/$$(LICENSE)/$(LICENSE)/g' -e 's/$$(REQUIRES)/$(REQUIRES)/g' -e 's/$$(URLS)/$(URLS)/g' -e 's/$$(AUTHOR)/$(AUTHOR)/g' -e 's/$$(SUMMARY)/$(SUMMARY)/g' -e 's/$$(DESCRIPTION)/$(DESCRIPTION)/g' -e 's/$$(PACKAGER)/$(PACKAGER)/g'  -e 's/$$(VENDOR)/$(VENDOR)/g'  -e 's/$$(VERSION)/$(VERSION)/g' -e 's/$$(ARCH)/$(ARCH)/' -e 's/$$(YEAR)/$(shell date +%Y)/' $(TARGET).tpl > $(PACKAGE_DIR)/.PackageInfo
	mkdir -p $(PACKAGE_DIR)/apps
	mkdir -p $(PACKAGE_DIR)/bin
	mkdir -p $(PACKAGE_DIR)/data/deskbar/menu/Applications
	cp $(TARGET) $(PACKAGE_DIR)/apps/$(TARGET)
	mkdir -p $(PACKAGE_DIR)/data/$(TARGET)
	cp $(UPDATE_TARGET) $(PACKAGE_DIR)/data/$(TARGET)/$(UPDATE_TARGET)
	ln -s ../apps/$(TARGET) $(PACKAGE_DIR)/bin/$(TARGET)
	ln -s ../../../../apps/$(TARGET) $(PACKAGE_DIR)/data/deskbar/menu/Applications/$(TARGET)
	package create -C $(PACKAGE_DIR) $(TARGET)-$(VERSION)-$(REVISION)-$(ARCH).hpkg	



