## Build instructions

### Prerequisites

1. `cmake`, `pkg-config`, and (optionally, to rebuild `dciodvfy` for Apple Silicon) `imake` must be in the system's `PATH` or installed at `/opt/local/bin` (MacPorts) or `/opt/homebrew/bin` (Homebrew).
3. `git-lfs` must be in the installed (for VTK-m) (https://git-lfs.github.com/) 
4. Patience or a fast Mac, a full build takes from 5 minutes to 30 minutes.

### Build

1. Clone the repository: `git clone https://github.com/frnext/horos.git`

### Option 1 (GUI)

1. Open `Horos.xcodeproj` in Xcode
2. Build (Command+B)

### Option 2 (terminal)

1. Go to the project root directory
2. `make`

## Additional remarks

The project uses git submodules and depends on files that are in a zipped format.
The build process takes care of these dependencies, but you can invoke the steps manually:

- To unzip the binaries, you can build the target `Unzip Binaries`
- To initialize the submodules: `git submodule update --init --recursive`

### Rebuilding `dciodvfy` for Apple Silicon

`Binaries/dciodvfy.zip` ships the upstream prebuilt binary (`x86_64`). To avoid distributing modified binary archives while supporting native Apple Silicon execution (without Rosetta), rebuild `dciodvfy` natively from David Clunie's [dicom3tools](https://www.dclunie.com/dicom3tools.html) source distribution (verified with snapshot `1.00.snapshot.20260927113651`, which builds a universal `x86_64`/`arm64` binary on Apple Silicon):

1. Install `imake` (e.g. via MacPorts: `sudo port install imake`, ensuring `/opt/local/bin` is in `PATH`).
2. Download and unpack a `dicom3tools` snapshot (e.g. `1.00.snapshot.20260927113651` from `dclunie.com/dicom3tools/workinprogress/` or Debian Med's `upstream/1.00_20260927113651` mirror).
3. Inside the unpacked `dicom3tools` source directory, configure and build `dciodvfy`:
   ```sh
   ./Configure
   imake -I./config -DInstallInTopDir -DOptimizeLevel=-O2
   make Makefiles && make setplatform
   make -C libsrc depend && make -C libsrc/src/locale all
   make -C libsrc -j$(sysctl -n hw.ncpu)
   make -C appsrc/dcfile dciodvfy
   ```
4. Copy the resulting binary to `Binaries/dciodvfy`:
   ```sh
   cp -f appsrc/dcfile/dciodvfy /path/to/horos/Binaries/dciodvfy
   ```
   `Horos/Scripts/Horos/Unzip.sh` runs `unzip -uo dciodvfy.zip`, so a newer local `Binaries/dciodvfy` binary will be preserved during Xcode builds and copied into `Horos.app/Contents/Resources/dciodvfy`.

For more information on this code, visit [horosproject.org](https://horosproject.org/get-involved/)
