# EZScoring 2.0 -- command line build for modern macOS
CC     = clang
ARCH   = -arch arm64 -arch x86_64 -mmacosx-version-min=11.0
# -Wno-comment: the banner comments contain "/*" on purpose
CFLAGS = $(ARCH) -O2 -Wall -Wno-comment
LDLIBS = -ledit -lsqlite3

# every .c file in src/ is part of the engine: a new file needs no list entry
SRCS = $(wildcard src/*.c)

ezscoring: $(SRCS) src/*.h src/ezscoring.ext
	$(CC) $(CFLAGS) -o ezscoring $(SRCS) $(LDLIBS)

# run the transcript tests in tests/ (tests/run.sh --update rewrites the expected output)
test: ezscoring
	tests/run.sh

# assemble EZScoring.app locally, then 'make install' copies it to /Applications
# .PHONY is required: the 'app' target name collides with the app/ directory
.PHONY: app install icon clean sandbox appstore test
APP = EZScoring.app

# every .m file in app/ except make_icon.m (a separate tool) is the window app
GUI_SRCS = $(filter-out app/make_icon.m,$(wildcard app/*.m))

EZScoringGUI: $(GUI_SRCS) app/*.h
	$(CC) $(ARCH) -O2 -Wall -Wno-comment -fobjc-arc -framework Cocoa -o EZScoringGUI $(GUI_SRCS)

app: ezscoring EZScoringGUI
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp app/Info.plist $(APP)/Contents/
	cp EZScoringGUI $(APP)/Contents/MacOS/EZScoring
	cp ezscoring ezscoring.hlp $(APP)/Contents/Resources/
	cp app/EZScoring.icns app/EZScoringMark.jpg app/Splash.webp $(APP)/Contents/Resources/
	cp -R app/Seed $(APP)/Contents/Resources/Seed
	xattr -cr $(APP)
	codesign -s - --force --deep $(APP)

# regenerate app/EZScoring.icns from app/icon_1024.png
icon:
	rm -rf /tmp/EZScoring.iconset && mkdir /tmp/EZScoring.iconset
	for s in 16 32 128 256 512; do \
	  sips -z $$s $$s app/icon_1024.png --out /tmp/EZScoring.iconset/icon_$${s}x$${s}.png >/dev/null; \
	  sips -z $$((s*2)) $$((s*2)) app/icon_1024.png --out /tmp/EZScoring.iconset/icon_$${s}x$${s}@2x.png >/dev/null; \
	done
	iconutil -c icns /tmp/EZScoring.iconset -o app/EZScoring.icns

install: app
	rm -rf /Applications/$(APP)
	cp -R $(APP) /Applications/
	@echo "EZScoring installed in /Applications."

clean:
	rm -f ezscoring
	rm -rf ezscoring.dSYM $(APP)

# sandboxed build for the Mac App Store.  'make sandbox' signs ad hoc, for testing the
# sandbox locally; 'make appstore SIGN_APP="3rd Party Mac Developer Application: ..."
# SIGN_PKG="3rd Party Mac Developer Installer: ..." PROFILE=path/to.provisionprofile'
# signs for upload and writes EZScoring.pkg
SIGN_APP ?= -
sandbox: app
	rm -rf $(APP) && $(MAKE) app >/dev/null
	cp $(PROFILE) $(APP)/Contents/embedded.provisionprofile 2>/dev/null || true
	codesign -s "$(SIGN_APP)" --force --entitlements app/EZScoringEngine.entitlements $(APP)/Contents/Resources/ezscoring
	codesign -s "$(SIGN_APP)" --force --options runtime --entitlements app/EZScoring.entitlements $(APP)

appstore: sandbox
	productbuild --component $(APP) /Applications --sign "$(SIGN_PKG)" EZScoring.pkg
