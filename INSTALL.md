# OpenEmulator installation instructions

These are developer instructions for building OpenEmulator. Users should download a pre-packaged [release](https://openemulator.github.io/) that is ready to use.

## macOS
We aim to be portable, but currently the only officially supported and tested platform is macOS.

To compile OpenEmulator for macOS you need Xcode (the full application, not only the command line tools) and several libraries installed with [Homebrew](https://brew.sh/).

The Xcode project expects Homebrew in `/opt/homebrew`, so it builds for Apple Silicon only, and the app requires macOS 27 or later, like the Homebrew libraries it links.

### Setup
After cloning this repository, `cd` into it and retrieve the libemulation sources:

	git submodule update --init --recursive

### Dependencies

	brew install cmake pkg-config libpng libzip portaudio libsndfile libsamplerate flac libogg libvorbis

### Build
First build libemulation:

	cmake -Smodules/libemulation -Bmodules/libemulation/build -DCMAKE_BUILD_TYPE=Release
	cmake --build modules/libemulation/build

Then open OpenEmulator.xcodeproj in Xcode, or run this command:

	xcodebuild

This creates the application bundle `OpenEmulator.app` in the build/Release directory. Repeat the libemulation build whenever its sources change.

If Xcode offers to update to the recommended settings, keep "User Script Sandboxing" set to No: the version number script needs to edit Info.plist.

### Tests
libemulation has component tests:

	cmake -Smodules/libemulation -Bmodules/libemulation/build/tests -DBUILD_TESTS=ON
	cmake --build modules/libemulation/build/tests
	ctest --test-dir modules/libemulation/build/tests
