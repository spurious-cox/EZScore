# EZScore 2.0 -- command line build for modern macOS
CC     = clang
ARCH   = -arch arm64 -arch x86_64 -mmacosx-version-min=11.0
CFLAGS = $(ARCH) -O2 -Wno-comment -Wno-deprecated-non-prototype -Wno-format \
         -Wno-incompatible-library-redeclaration -Wno-parentheses
LDLIBS = -ledit -lsqlite3

SRCS = src/ezscore.c src/editcmd.c src/keyword.c src/sendhelp.c \
       src/ezstat.c src/srtprnt.c src/meetdb.c src/cformat.c src/countries.c src/avery.c

ezscore: $(SRCS) src/*.h src/ezscore.ext
	$(CC) $(CFLAGS) -o ezscore $(SRCS) $(LDLIBS)

# assemble EZScore.app locally, then 'make install' copies it to /Applications
# .PHONY is required: the 'app' target name collides with the app/ directory
.PHONY: app install icon clean
APP = EZScore.app

EZScoreGUI: app/EZScoreGUI.m
	$(CC) $(ARCH) -O2 -fobjc-arc -framework Cocoa -o EZScoreGUI app/EZScoreGUI.m

app: ezscore EZScoreGUI
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp app/Info.plist $(APP)/Contents/
	cp EZScoreGUI $(APP)/Contents/MacOS/EZScore
	cp ezscore ezscore.hlp $(APP)/Contents/Resources/
	cp app/EZScore.icns app/EZScoreMark.jpg app/Splash.webp $(APP)/Contents/Resources/
	codesign -s - --force --deep $(APP)

# regenerate app/EZScore.icns from app/icon_1024.png
icon:
	rm -rf /tmp/EZScore.iconset && mkdir /tmp/EZScore.iconset
	for s in 16 32 128 256 512; do \
	  sips -z $$s $$s app/icon_1024.png --out /tmp/EZScore.iconset/icon_$${s}x$${s}.png >/dev/null; \
	  sips -z $$((s*2)) $$((s*2)) app/icon_1024.png --out /tmp/EZScore.iconset/icon_$${s}x$${s}@2x.png >/dev/null; \
	done
	iconutil -c icns /tmp/EZScore.iconset -o app/EZScore.icns

install: app
	rm -rf /Applications/$(APP)
	cp -R $(APP) /Applications/
	@echo "EZScore installed in /Applications."

clean:
	rm -f ezscore
	rm -rf ezscore.dSYM $(APP)
