**Dec 26, 2026**: Mesa v26.3.3 Hotfix (Module Packaging Fix)

## Magisk and KernelSU supported
## Android 14 and above required to install

* **Packaging Fix (Removed Duplicate `vendor/`):** Removed the redundant top-level `vendor/lib64/hw` directory from the Magisk/KernelSU module zip and kept only `system/vendor/lib64/hw/vulkan.adreno.so`. Previously, shipping both caused `install_module` to move `system/vendor` inside the existing `vendor/` directory, producing a nested `vendor/vendor/lib64/hw/vulkan.adreno.so` path that could trigger display/SystemUI crashes on OverlayFS-based metamodules (such as Hybrid Mount) and doubled the archive size.
* **Removed APatch Support:** Dropped `/data/adb/ap/util_functions.sh` handling from `update-binary` and updated documentation; only Magisk (v25.2+) and KernelSU are supported going forward.
* **Installer Cleanup:** Removed the unused `$MODPATH/vendor` permission block from `customize.sh` and bumped `versionCode` to `20261226`.
* **Turnip (Vulkan driver):** Unchanged Mesa 26.3.3 stable build, compiled with Android GCC 16 (`AmanoTeam/android-gcc-cross`), LLD linker, AArch64 TLSDESC (`-mtls-dialect=desc`), `-O2` with `b_ndebug=true`, and static C++ runtime (`-static-libstdc++`).

### Build Info
* All binaries stripped using `aarch64-unknown-linux-android-strip --strip-unneeded`.
* Compiled using **GCC 16** (`AmanoTeam/android-gcc-cross`) and linked with **LLD**.

### Credits
* **Build & Maintenance:** [**v3kt0r-87 (Shankar Vallabhan)**](https://github.com/v3kt0r-87)
* **Runtime Env Loader:** [**Vauzi-17**](https://github.com/Vauzi-17)
* **Telegram:** [@VEKTOR_87](https://t.me/VEKTOR_87)
* **Community Group:** [adreno_driver](https://t.me/adreno_driver_support_group)

---

**Dec 24, 2026**: Mesa v26.3.3 (Android GCC 16 + LLD)

## KernelSU, Magisk, and APatch supported
## Android 14 and above required to install

* **Turnip (Vulkan driver):** Updated to Mesa 26.3.3 stable, compiled with Android GCC 16 (`AmanoTeam/android-gcc-cross`), LLD linker, AArch64 TLSDESC (`-mtls-dialect=desc`), `-O2` with `b_ndebug=true`, and static C++ runtime (`-static-libstdc++`).
* **Build Script (Multi-Arch & Mirror):** Added automatic host architecture detection (`x86_64` / `aarch64` glibc / native Termux Bionic), enforced `set -e`, resolved `pkg-config` dynamically, and switched Mesa source downloads to `archive.mesa3d.org` to avoid GitLab HTTP 429 rate limits.
* **KernelSU & APatch:** Includes both `/vendor` and `/system/vendor` layouts with `same_process_hal_file` SELinux contexts.

### Build Info
* All binaries stripped using `aarch64-unknown-linux-android-strip --strip-unneeded`.
* Compiled using **GCC 16** (`AmanoTeam/android-gcc-cross`) and linked with **LLD**.

### Credits
* **Build & Maintenance:** [**v3kt0r-87 (Shankar Vallabhan)**](https://github.com/v3kt0r-87)
* **Runtime Env Loader:** [**Vauzi-17**](https://github.com/Vauzi-17)
* **Telegram:** [@VEKTOR_87](https://t.me/VEKTOR_87)
* **Community Group:** [adreno_driver](https://t.me/adreno_driver_support_group)

---

**Dec 04, 2026**: Mesa v26.3.1 (Android GCC 16 + LLD)

## KernelSU, Magisk, and APatch supported
## Android 14 and above required to install

* **Release Build Optimization (`-O2`, `b_ndebug=true`):** Switched Meson from `-Dbuildtype=release` (`-O3`) to `-Doptimization=2 -Ddebug=false -Db_ndebug=true` for safer GCC `-O2` codegen without debug symbols or runtime `assert()` overhead.
* **Turnip (Vulkan driver):** Mesa 26.3.1 stable compiled with Android GCC 16 (`AmanoTeam/android-gcc-cross`), LLD linker, AArch64 TLSDESC (`-mtls-dialect=desc`), and static C++ runtime (`-static-libstdc++`).
* **KernelSU & APatch:** Includes both `/vendor` and `/system/vendor` layouts with `same_process_hal_file` SELinux contexts.

### Build Info
* All binaries stripped using `aarch64-unknown-linux-android-strip --strip-unneeded`.
* Compiled using **GCC 16** (`AmanoTeam/android-gcc-cross`) and linked with **LLD**.

### Credits
* **Build & Maintenance:** [**v3kt0r-87 (Shankar Vallabhan)**](https://github.com/v3kt0r-87)
* **Runtime Env Loader:** [**Vauzi-17**](https://github.com/Vauzi-17)
* **Telegram:** [@VEKTOR_87](https://t.me/VEKTOR_87)
* **Community Group:** [adreno_driver](https://t.me/adreno_driver_support_group)

---

**Dec 03, 2026**: Mesa v26.3.1 (Android GCC 16 + LLD)

## KernelSU, Magisk, and APatch supported
## Android 14 and above required to install

* **Module ID Update (`turnip-mesa-gcc`):** Switched module ID from `turnip-mesa` to `turnip-mesa-gcc` on the new default `stable-gcc-build` branch to separate GCC builds from `legacy-ndk-build`.
* **Runtime Config Loader (`20-default-env.py`):** Added runtime `default_env.conf` override support (app-specific `Android/data/<package>/files/` or `/sdcard/default_env.conf`, with `turnip_env.log` output) — credits to [@Vauzi-17](https://github.com/Vauzi-17).
* **Toolchain Switch (No NDK):** Built with `AmanoTeam/android-gcc-cross` (GCC 16.2.1 + Bionic sysroot) and `ld.lld` instead of Android NDK, reducing the toolchain download by ~491 MiB.
* **Turnip (Vulkan driver):** Mesa 26.3.1 stable with AArch64 TLSDESC (`-mtls-dialect=desc`) and static C++ runtime (`-static-libstdc++`).
* **KernelSU & APatch:** Includes both `/vendor` and `/system/vendor` layouts with `same_process_hal_file` SELinux contexts.

### Build Info
* All binaries stripped using `aarch64-unknown-linux-android-strip --strip-unneeded`.
* Compiled using **GCC 16.2.1** (`AmanoTeam/android-gcc-cross`) and linked with **LLD**.

### Credits
* **Build & Maintenance:** [**v3kt0r-87 (Shankar Vallabhan)**](https://github.com/v3kt0r-87)
* **Runtime Env Loader:** [**Vauzi-17**](https://github.com/Vauzi-17)
* **Telegram:** [@VEKTOR_87](https://t.me/VEKTOR_87)
* **Community Group:** [adreno_driver](https://t.me/adreno_driver_support_group)

---

**Nov 29, 2026**: Mesa v26.3.1 Hotfix (KernelSU & APatch OverlayFS)

## KernelSU, Magisk, and APatch supported
## Android 14 and above required to install

* **KernelSU & APatch Fix:** Added native `/vendor` partition layout alongside `/system/vendor` with appropriate SELinux contexts, resolving module overlay issues on devices with dedicated vendor partitions (e.g. Lenovo Legion Y700).
* **Turnip (Vulkan driver):** Mesa 26.3.1 stable.
* Full compatibility and performance optimizations for Qualcomm Adreno GPUs.

### Build Info
* All binaries **stripped using `llvm-strip`** to reduce size and remove debug info.
* Compiled using **Android NDK r30**.

### Credits
* **Build & Maintenance:** [**v3kt0r-87 (Shankar Vallabhan)**](https://github.com/v3kt0r-87)
* **Telegram:** [@VEKTOR_87](https://t.me/VEKTOR_87)
* **Community Group:** [adreno_driver](https://t.me/adreno_driver_support_group)

---

**Nov 20, 2026**: Updated Mesa to v26.3.1

## KernelSU, Magisk, and APatch supported
## Android 14 and above required to install

* **Turnip (Vulkan driver)** upgraded to **Mesa 26.3.1**, synced with latest upstream changes.
* Continued **performance improvements** and **bug fixes** for various Vulkan games and applications.
* Enhanced compatibility and support for newer **Qualcomm Adreno GPUs**.
* Additional tuning for Android-specific driver quirks and rendering edge cases.

### Build Info
* All binaries **stripped using `llvm-strip`** to reduce size and remove debug info.
* Compiled using **Android NDK r30**.

### Credits
* **Build & Maintenance:** [**v3kt0r-87 (Shankar Vallabhan)**](https://github.com/v3kt0r-87)
* **Telegram:** [@VEKTOR_87](https://t.me/VEKTOR_87)
* **Community Group:** [adreno_driver](https://t.me/adreno_driver_support_group)

---

**Sep 19, 2026**: Updated Mesa to v26.2.3

**Magisk, KernelSU, and APatch supported**

**Requires Android 14 to install**

1. Updated Mesa to v26.2.3
2. Updated Android NDK to stable r30
3. Fixed SELinux context for vulkan driver (`same_process_hal_file`)
4. Optimized GPU Cache Cleaner to single-pass targeted traversal (fixes installer freezes)
5. Added cache cleanup on module uninstallation
6. Added DT_SONAME patching and symbol stripping (`llvm-strip`)
7. Fixed module installer compatibility and syntax checks

---

**Aug 14, 2026**: Updated Mesa to v26.2.0

Turnip drivers from now on will be delayed as I no longer have time / interest to maintain this.

I will try to keep this project up to date as much as I can.

**Magisk and KernelSU supported**

**Requires Android 14 to install**

1. Updated Android NDK to 30 beta2
2. LTO support removed to fix issues when building Mesa 26.2.0
3. Added uninstall script and minor improvements
4. Updated minimum Magisk version to v25.0
5. Now supports auto-updates via Magisk / KernelSU
6. GPU Cache Cleaner is now included in MAGISK / KSU builds (no manual cleanup needed)
