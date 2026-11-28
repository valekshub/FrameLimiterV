.PHONY: build install-app release clean

build:
	chmod +x scripts/build.sh scripts/install-lsenv.sh
	./scripts/build.sh

install-app: build
	rm -rf /Applications/FrameLimiterV.app
	cp -R build/FrameLimiterV.app /Applications/FrameLimiterV.app
	/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister -f /Applications/FrameLimiterV.app
	@echo "installed: /Applications/FrameLimiterV.app"

release: build
	rm -f build/FrameLimiterV-universal.zip
	ditto -c -k --sequesterRsrc --keepParent build/FrameLimiterV.app build/FrameLimiterV-universal.zip
	@echo "packaged: build/FrameLimiterV-universal.zip"

clean:
	rm -rf build
