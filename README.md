# LineageOS 24 on mainline Linux for the Poco F1 (experimental patches)

Patches on top of LineageOS 24 and mainline Linux 7.4-rc1 for the Xiaomi Poco F1
(`beryllium_mainline`, Snapdragon 845). They work on the camera, hardware video,
GPS, sensors, Bluetooth and an experimental AirDrop service.

**Based on the Poco F1 mainline port by [Jiro-SDM845M](https://github.com/Jiro-SDM845M).**
The device trees and the kernel that these patches change come from there. This is a
separate project: please do not report problems with these patches to Jiro.

> [!CAUTION]
> **THIS CAN BREAK YOUR PHONE.** Installing a ROM made from these patches can leave
> your Poco F1 unable to start (bricked), possibly for good, and can erase all your
> data. You do this **at your own risk**. Nobody here is responsible for broken
> phones, lost data, lost warranty or anything else that goes wrong.
> If you do not know how to rescue a phone that will not start, do not install it.

**This project is not in active development.** Do not expect updates, fixes or support.
It is shared as it is, so that others can learn from it or continue it.

**It is unfinished and not a daily-use ROM.** The back camera and
video playback are broken. There is no ready-made download here, only source patches.

## Warning

- **Only for the Xiaomi Poco F1 (`beryllium`).** Never install it on another phone.
- **Back up everything first**, including the EFS and persist partitions. If those
  are lost, the mobile network and the sensors may stop working for good.
- Have the official firmware and a working recovery ready before you start, and keep
  the battery above 50%.
- **Do not count on it for emergency calls.** Calls and mobile network are untested.
- This is a test version. Drivers for the camera, video, charging and Wi-Fi were
  changed, so crashes, heat, battery drain and data loss are possible.
- The build uses the public Android **test keys**. Anyone can sign a package that
  such a ROM trusts. Do not use it for banking or private data.
- **Bluetooth address:** the device tree sets the firmware's default address, so
  every phone built from these patches has the same one. Change
  `local-bd-address` in `sdm845-xiaomi-beryllium-common.dtsi` for your own build.
- AirDrop support is unofficial, reverse-engineered and not connected to Apple.
  It uses raw Wi-Fi frame injection, which is off unless AirDrop is switched on.
  Only use it with your own devices and follow your local radio rules.
- Most of this code was written with AI assistance (Google Gemini, DeepSeek and
  Claude) and tested on one phone only.
  Read it before you trust it.

## What works and what does not

Tested on one Poco F1. "Earlier build" means that it was not tested again on the
last version of the patches.

| Feature | State |
|---|---|
| Boot, display, touch, Wi-Fi, SELinux enforcing | Works |
| Microphone, speaker, Bluetooth | Worked in an earlier build |
| AirDrop to and from an iPad | Worked in both directions before it was built into the ROM (302 MB file, about 0.5 MB/s, channel 6 only). The built-in version is untested |
| **Back camera** | **Broken in the last build.** Photos and continuous autofocus worked in the build before it, so the newest changes probably broke it |
| Back camera recording | Did not start. A fix is included, but not confirmed |
| Front camera recording | Recorded, but the timer froze at the start (slow). A fix is included, but not confirmed |
| Tap to focus | Included, not confirmed |
| **Video playback** | **Plays with picture errors (artifacts)**, in the gallery and in the browser |
| Hardware HEVC | Not done |
| GPS | Found no position in the last real test. Later fixes are untested |
| Sensors, auto brightness | Fixes included, need more testing |
| Flash photo, screen recording | Untested |
| Mobile network and calls | Untested |
| Suspend (deep sleep) | Switched off in the device tree, so expect higher battery use |

Good places to start: the failing request in the back camera is
`constructDefaultRequestSettings` in the libcamera HAL
(`patches/external__libcamera.patch`). For the video errors, look at
`patches/external__v4l2_codec2.patch`, the venus driver in
`patches/kernel__xiaomi__sdm845.patch` and `patches/external__minigbm-upstream.patch`.

## What is in this repository

- `patches/`: one patch for each changed source repository
- `patches/BASES.tsv`: the original repository and exact commit for each patch
- `build/local_manifest.xml`: the extra repositories to sync
- `build/Containerfile`, `build/apply.sh`, `build/build.sh`: build tools

Left out on purpose, because it is not ours to share or can be built from source:

- Qualcomm and Xiaomi firmware
- the factory sensor settings
- ready-made binaries (the AirDrop app and `owly`), which you can build from source
- our test files. `owly`'s own older tests may fail with the patch

## How to build

You need a Linux PC with Podman, about 400 GB of free disk space, and 32 GB RAM
plus about 24 GB of swap. The first build takes hours.

1. **Build the container and get the source**

   ```sh
   git clone <this repository> beryllium-patches
   podman build -t android-build -f beryllium-patches/build/Containerfile beryllium-patches/build
   mkdir -p lineage home
   podman run --rm -it --userns=keep-id --ulimit nofile=65536:65536 -e HOME=/home/build \
     -v "$PWD/lineage:/android" -v "$PWD/home:/home/build" \
     -v "$PWD/beryllium-patches:/patches:ro" -w /android android-build bash
   ```

   Then, inside the container:

   ```sh
   git config --global user.name builder
   git config --global user.email builder@example.invalid
   repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs
   mkdir -p .repo/local_manifests
   cp /patches/build/local_manifest.xml .repo/local_manifests/beryllium.xml
   repo sync -c -j8
   ```

2. **Apply the patches**

   ```sh
   /patches/build/apply.sh /android
   ```

   The script checks every patch before it changes anything. If one does not fit,
   check out the commit listed in `patches/BASES.tsv` for that repository.

3. **Add the firmware from your own phone** (or from its official MIUI firmware) in
   `device/xiaomi/beryllium-mainline/firmware/blobs/`:

   ```text
   tas2559_uCDSP.bin
   ath10k/WCN3990/hw1.0/board-2.bin
   qcom/sdm845/Xiaomi/beryllium/
     a630_zap.mbn adsp.mbn cdsp.mbn ipa_fws.mbn mba.mbn modem.mbn slpi.mbn
     venus.mbn wlanmdsp.mbn adspr.jsn adspua.jsn cdspr.jsn modemr.jsn
     modemuw.jsn slpir.jsn slpius.jsn
   ```

   The `.mbn` files are single-file ("squashed") images. The sdm845-mainline
   project explains how to make them. Put the factory sensor `*.json` files in
   `device/xiaomi/beryllium-mainline/sensors/config/`, or the sensors will not work.

4. **AirDrop (optional).** Without this step, `apply.sh` leaves AirDrop out.
   Check out `owly` at the commit in `BASES.tsv`, apply `patches/owly.patch`, and build:

   ```sh
   rustup target add aarch64-unknown-linux-musl
   export CC_aarch64_unknown_linux_musl=clang AR_aarch64_unknown_linux_musl=llvm-ar
   export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER=rust-lld
   cargo build --locked --release -p owly-cli --target aarch64-unknown-linux-musl
   ```

   For the app, check out [qualcomm-airdrop](https://github.com/Th0rgal/qualcomm-airdrop)
   at the commit in `BASES.tsv`, apply `patches/razr-airdrop-app.patch`, and run
   `gradle :app:assembleRelease` in `android-app/` (needs a JDK and the Android SDK).

   Put the results at `airdrop/prebuilts/owly` and `airdrop/prebuilts/RazrAirDrop.apk`
   in the `beryllium-mainline` device tree. If you do this after running `apply.sh`,
   rename `airdrop/Android.bp.disabled` back to `Android.bp` and put the `# AirDrop`
   package list from the patch back in `device.mk`.

5. **Build**

   ```sh
   bash /patches/build/build.sh
   ```

   The ZIP is written to `out/target/product/beryllium_mainline/`. Use `JOBS=4` if
   the PC runs out of memory.

6. **Install** (only as an update over an existing `beryllium_mainline` install):

   ```sh
   adb reboot sideload-auto-reboot
   adb sideload out/target/product/beryllium_mainline/lineage-24.0-*.zip
   ```

   `adb` stopping at about 47% with `Total xfer: 1.00x` is normal. Keep the ZIP of
   your last working ROM, so you can go back.

These steps were written from a working build setup. They have not been repeated
from an empty folder.

## Credits

This stands on other people's work:

- [LineageOS](https://github.com/LineageOS) and the Android Open Source Project
- **[Jiro-SDM845M](https://github.com/Jiro-SDM845M)**, the base of this project:
  - [Poco F1 device tree](https://github.com/Jiro-SDM845M/android_device_xiaomi_beryllium-mainline)
  - [common Xiaomi SDM845 device tree](https://github.com/Jiro-SDM845M/android_device_xiaomi_sdm845-mainline)
  - [mainline Qualcomm common tree](https://github.com/Jiro-SDM845M/android_device_mainline_qcom-common)
  - [SDM845 kernel](https://github.com/Jiro-SDM845M/android_kernel_xiaomi_sdm845)
- [me-cafebabe-aosp-mainline](https://github.com/me-cafebabe-aosp-mainline): libssc, libqmi and other mainline parts
- the sdm845-mainline and Linux kernel developers
- [owly](https://github.com/t4t5/owly) by T4T5 (MIT), the AWDL and AirDrop program, and the
  [RenzVillegas24 fork](https://github.com/RenzVillegas24/owly) that `owly.patch` is based on
- [qualcomm-airdrop](https://github.com/Th0rgal/qualcomm-airdrop) by Thomas Marchand (MIT):
  the original AirDrop app that `razr-airdrop-app.patch` changes, and parts of `owly.patch`
- [mi8pro-airdrop](https://github.com/shrimpapplepro/mi8pro-airdrop) by shrimpapplepro (MIT):
  a port to another WCN3990 phone. Parts of `owly.patch` match its code
- [CrossPair](https://github.com/RenzVillegas24/CrossPair) and
  [qcacld-monitor-injection](https://github.com/ex18a/qcacld-monitor-injection): ideas for
  frame injection on this Wi-Fi chip
- [Open Wireless Link](https://owlink.org) (SEEMOO, TU Darmstadt): the original AWDL and
  AirDrop research
- [libcamera](https://libcamera.org) and [raspberry-vanilla](https://github.com/raspberry-vanilla) for its Android port
- Mesa/Freedreno, minigbm and v4l2_codec2 developers
- Xiaomi's GPL kernel source, for the S5K3T1 camera sensor tables

## Licence

Each patch has the licence of the project it changes, and files with their own
licence header keep it. For example, the kernel is GPL-2.0, libcamera is mostly
LGPL-2.1-or-later and libssc is GPL-3.0. The MIT licence texts for owly,
qualcomm-airdrop and mi8pro-airdrop are in `LICENSES/`.

There is **no warranty of any kind**. To the extent the law allows, the authors are
not liable for any damage.

Apple, AirDrop and iPad are trademarks of Apple Inc. Poco and Xiaomi are trademarks
of Xiaomi. This project is not connected to any of them.
