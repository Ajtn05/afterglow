.PHONY: bundle run

bundle:
	swift build -c release
	mkdir -p Afterglow.app/Contents/MacOS Afterglow.app/Contents/Resources
	cp "$$(swift build -c release --show-bin-path)/Afterglow" Afterglow.app/Contents/MacOS/Afterglow
	cp Resources/Info.plist Afterglow.app/Contents/Info.plist
	cp Resources/Afterglow.icns Afterglow.app/Contents/Resources/Afterglow.icns

run: bundle
	open Afterglow.app
