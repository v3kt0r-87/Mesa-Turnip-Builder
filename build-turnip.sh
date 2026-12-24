#!/bin/bash -e
set -e

# Define colors for terminal output
green='\033[0;32m'
red='\033[0;31m'
nocolor='\033[0m'

# Define Android GCC toolchain directory and target SDK
gccdir="android-gcc-cross"
sdkver="34"

# Define Mesa version and download URL
mesa_ver="26.3.3"
mesadir="mesa-${mesa_ver}"
mesaver="https://archive.mesa3d.org/mesa-${mesa_ver}.tar.xz"

# Define working directories
script_dir="$(cd "$(dirname "$0")" && pwd)"
workdir="$(pwd)/turnip_workdir"         # Base directory for all operations
magiskdir="$workdir/turnip_module"      # Directory to create the Magisk module

DRIVER_FILE="vulkan.turnip.so"          # Output Vulkan Driver (emulator)
META_FILE="meta.json"                   # Metadata

ZIP_FILE_MAGISK="Turnip-${mesa_ver}-gcc-MAGISK-KSU.zip"
ZIP_FILE_EMULATOR="Turnip-${mesa_ver}-gcc-EMULATOR.zip" 

# List of required packages to build the Turnip driver
deps="meson ninja patchelf unzip curl flex bison zip gcc g++ lld tar xz ccache pkg-config python3"
[ -t 1 ] && clear || true

echo "Checking system for required dependencies..."

# Check for required dependencies 
for deps_chk in $deps; do

    [ -t 1 ] && sleep 0.25 || true
    if command -v "$deps_chk" >/dev/null 2>&1; then
        if [ "$deps_chk" = "meson" ]; then
            meson_ver=$(meson --version 2>/dev/null || echo "0")
            if [ "$(printf '%s\n' "1.4.0" "$meson_ver" | sort -V | head -n1)" != "1.4.0" ]; then
                echo -e "$red - meson found ($meson_ver), but >= 1.4.0 is required. Upgrade with: pip3 install --upgrade --break-system-packages meson $nocolor"
                deps_missing=1
            else
                echo -e "$green - meson found ($meson_ver) $nocolor"
            fi
        else
            echo -e "$green - $deps_chk found $nocolor"
        fi
    else
        echo -e "$red - $deps_chk not found, cannot continue. $nocolor"
        deps_missing=1
    fi
done

# Check for required Python modules used by Mesa's meson.build
if command -v python3 >/dev/null 2>&1; then
    for pymod in mako yaml packaging; do
        if python3 -c "import ${pymod}" >/dev/null 2>&1; then
            echo -e "$green - python3-${pymod} found $nocolor"
        else
            echo -e "$red - python3 module '${pymod}' not found. Install with: sudo apt install python3-mako python3-yaml python3-packaging $nocolor"
            deps_missing=1
        fi
    done
fi

if [ "${deps_missing:-0}" = "1" ]; then
    echo -e "$red Missing or outdated dependencies. Please install them and try again. $nocolor"
    exit 1
fi

[ -t 1 ] && sleep 0.25 || true
[ -t 1 ] && clear || true

# Detect host architecture for the Android GCC cross-toolchain
host_arch="$(uname -m)"
case "$host_arch" in
    x86_64)
        gcc_host="x86_64-unknown-linux-gnu"
        ;;
    aarch64|arm64)
        # Use Bionic toolchain only for native Termux; glibc distros (incl. Cortex) need -gnu
        if [ "$(uname -o 2>/dev/null)" = "Android" ] && ! ldd --version 2>&1 | grep -qiE 'glibc|gnu libc'; then
            gcc_host="aarch64-unknown-linux-android"
        else
            gcc_host="aarch64-unknown-linux-gnu"
        fi
        ;;
    *)
        echo -e "$red Unsupported host architecture: $host_arch (expected x86_64 or aarch64/arm64) $nocolor"
        exit 1
        ;;
esac
gccver="https://github.com/AmanoTeam/android-gcc-cross/releases/latest/download/${gcc_host}.tar.xz"
echo -e "$green Detected host: $host_arch ($gcc_host) $nocolor" $'\n'

# Clean work directory if it exists
if [ -d "$workdir" ]; then
    echo "Work directory already exists. Cleaning before proceeding..." $'\n'
    rm -rf "$workdir"
    sleep 0.25
fi

echo "Creating and entering the work directory..." $'\n'
mkdir -p "$workdir" && cd "$_"

# Download Android GCC toolchain
echo "Downloading Android GCC toolchain..." $'\n'
curl -sSL --fail "$gccver" --output "${gccdir}.tar.xz"

[ -t 1 ] && clear || true

echo "Extracting Android GCC toolchain..." $'\n'
tar -xf "${gccdir}.tar.xz"
rm -f "${gccdir}.tar.xz"

# Download Mesa source
echo "Downloading Latest Mesa source ..." $'\n'
curl -sSL --fail "$mesaver" --output "$mesadir".tar.xz

[ -t 1 ] && clear || true

echo "Extracting Mesa source..." $'\n'
tar -xf "$mesadir".tar.xz
rm -f "$mesadir".tar.xz
cd "$mesadir"

# Mesa adds Clang/LLD-only TLS flags for Android SDK >= 29; strip them for GCC/BFD
sed -i "/-fno-emulated-tls/d; /-Wl,-plugin-opt=-emulated-tls=0/d" meson.build

# Apply runtime default_env.conf loader patch
python3 "$script_dir/patches/20-default-env.py"

# Resolve target Android GCC toolchain binaries without polluting host CC/CXX
export PINO_STATIC_RUNTIME=true
eval "$(
    PATH="$workdir/$gccdir/bin:$PATH"
    source "$workdir/$gccdir/build/autotools/aarch64-unknown-linux-android${sdkver}.sh"
    printf 'TARGET_CC=%q\nTARGET_CXX=%q\nTARGET_AR=%q\nTARGET_STRIP=%q\n' \
        "$(command -v "$CC")" "$(command -v "$CXX")" "$(command -v "$AR")" "$(command -v "$STRIP")"
)"

echo "Creating Meson cross file..." $'\n'
mkdir -p "$workdir/$gccdir/pkg-config"

cat <<EOF >"android-aarch64.txt"
[binaries]
ar = '$TARGET_AR'
c = ['ccache', '$TARGET_CC']
cpp = ['ccache', '$TARGET_CXX', '-fno-exceptions', '-fno-unwind-tables', '-fno-asynchronous-unwind-tables', '-static-libstdc++', '-Wno-error=c++11-narrowing']
c_ld = 'lld'
cpp_ld = 'lld'
strip = '$TARGET_STRIP'
pkg-config = ['env', 'PKG_CONFIG_LIBDIR=$workdir/$gccdir/pkg-config', '$(command -v pkg-config)']

[host_machine]
system = 'android'
cpu_family = 'aarch64'
cpu = 'armv8'
endian = 'little'
EOF

cat <<EOF >"native.txt"
[binaries]
c = ['ccache', 'gcc']
cpp = ['ccache', 'g++']
ar = 'ar'
strip = 'strip'
c_ld = 'lld'
cpp_ld = 'lld'
EOF

echo "Generating build files..." $'\n'
if ! CC=gcc CXX=g++ meson setup build-android-aarch64 \
    --cross-file "$workdir/$mesadir/android-aarch64.txt" \
    --native-file "$workdir/$mesadir/native.txt" \
    -Doptimization=2 \
    -Ddebug=false \
    -Db_ndebug=true \
    -Dplatforms=android \
    -Dplatform-sdk-version="$sdkver" \
    -Dandroid-stub=true \
    -Dgallium-drivers= \
    -Dvulkan-drivers=freedreno \
    -Dfreedreno-kmds=kgsl \
    -Degl=disabled \
    -Dc_args=-mtls-dialect=desc \
    -Dcpp_args=-mtls-dialect=desc \
    -Dstrip=true &> "$workdir/meson_log"; then
    echo -e "$red Meson setup failed! Log: $nocolor"
    cat "$workdir/meson_log"
    exit 1
fi

# Compile build files using Ninja
echo "Compiling build files..." $'\n'
if ! ninja -C build-android-aarch64 &> "$workdir"/ninja_log; then
    echo -e "$red Ninja compilation failed! Log: $nocolor"
    cat "$workdir/ninja_log"
    exit 1
fi

echo "Stripping and patching driver binaries..." $'\n'
driver_src="$workdir/$mesadir/build-android-aarch64/src/freedreno/vulkan/libvulkan_freedreno.so"
if [ ! -f "$driver_src" ]; then
    echo -e "$red Build failed! libvulkan_freedreno.so not found at $driver_src $nocolor" && exit 1
fi

cp "$driver_src" "$workdir/libvulkan_freedreno.so"
cd "$workdir"

# Strip unneeded debug symbols to reduce size from ~60MB+ to ~15-20MB
"$TARGET_STRIP" --strip-unneeded libvulkan_freedreno.so

# Prepare driver files for Magisk and Emulator
cp libvulkan_freedreno.so vulkan.adreno.so
cp libvulkan_freedreno.so "$DRIVER_FILE"

# Set DT_SONAME using patchelf to match driver filenames
patchelf --set-soname vulkan.adreno.so vulkan.adreno.so
patchelf --set-soname "$DRIVER_FILE" "$DRIVER_FILE"

echo "Prepare magisk module structure..." $'\n'
p1="system/vendor/lib64/hw"
p2="vendor/lib64/hw"
mkdir -p "$magiskdir/$p1"
mkdir -p "$magiskdir/$p2"
cp "$workdir/vulkan.adreno.so" "$magiskdir/$p1/"
cp "$workdir/vulkan.adreno.so" "$magiskdir/$p2/"
cd "$magiskdir"

meta="META-INF/com/google/android"
mkdir -p "$meta"

# Create update-binary
cat <<'EOF' >"$meta/update-binary"
#!/sbin/sh

#################
# Initialization
#################

umask 022

# echo before loading util_functions
ui_print() { echo "$1"; }

require_new_magisk() {
  ui_print "*******************************"
  ui_print " Please install Magisk v25.2+! "
  ui_print "*******************************"
  exit 1
}

#########################
# Load util_functions.sh
#########################

OUTFD=$2
ZIPFILE=$3

mount /data 2>/dev/null

if [ -f /data/adb/magisk/util_functions.sh ]; then
  . /data/adb/magisk/util_functions.sh
elif [ -f /data/adb/ksu/util_functions.sh ]; then
  . /data/adb/ksu/util_functions.sh
elif [ -f /data/adb/ap/util_functions.sh ]; then
  . /data/adb/ap/util_functions.sh
else
  require_new_magisk
fi

[ -n "$MAGISK_VER_CODE" ] && [ "$MAGISK_VER_CODE" -lt 25200 ] && require_new_magisk

install_module
exit 0
EOF

# Create updater-script
cat <<'EOF' >"$meta/updater-script"
#MAGISK
EOF

cat <<'EOF' >"uninstall.sh"
#!/system/bin/sh
find /data/user/*/*/*cache /data/data/*/*cache /data/user_de/*/*/*cache -mindepth 1 -maxdepth 3 \
    \( -iname "*shader*" -o -iname "*graphitecache*" -o -iname "*gpucache*" \) \
    -exec rm -rf {} + 2>/dev/null || true
EOF

cat <<EOF >"module.prop"
id=turnip-mesa-gcc
name=Freedreno Turnip Vulkan Driver GCC
version=v${mesa_ver}-gcc
versionCode=20261224
author=V3KT0R-87
description=Turnip is an open-source vulkan driver for devices with Adreno 6xx-8xx GPUs.
updateJson=https://raw.githubusercontent.com/v3kt0r-87/Mesa-Turnip-Builder/refs/heads/stable-gcc-build/update.json
EOF

cat <<'EOF' >"customize.sh"
MODVER=`grep_prop version $MODPATH/module.prop`
MODVERCODE=`grep_prop versionCode $MODPATH/module.prop`

ui_print ""
ui_print "Version=$MODVER "
ui_print "MagiskVersion=$MAGISK_VER"
ui_print ""
ui_print "Freedreno Turnip Vulkan Driver -V3KT0R"
ui_print "Adreno Driver Support Group - Telegram"
ui_print ""
sleep 1.25

ui_print ""
ui_print "Checking Device info ..."
sleep 1.25

SDK_VER=$(getprop ro.build.version.sdk)
[ -z "$SDK_VER" ] && SDK_VER=$(getprop ro.system.build.version.sdk)
[ "${SDK_VER:-0}" -lt 34 ] && abort "Android 14 is now required! Aborting ..."
ui_print ""
ui_print "Everything looks fine .... proceeding"
ui_print ""
ui_print "Installing Driver Please Wait ..."
ui_print ""

sleep 1.25
set_perm_recursive $MODPATH/system 0 0 0755 0644
set_perm $MODPATH/system/vendor/lib64/hw/vulkan.adreno.so 0 0 0644 u:object_r:same_process_hal_file:s0

if [ -d "$MODPATH/vendor" ]; then
    set_perm_recursive $MODPATH/vendor 0 0 0755 0644
    set_perm $MODPATH/vendor/lib64/hw/vulkan.adreno.so 0 0 0644 u:object_r:same_process_hal_file:s0
fi

ui_print ""
ui_print " Cleaning GPU Cache ... Please wait!"
find /data/user/*/*/*cache /data/data/*/*cache /data/user_de/*/*/*cache -mindepth 1 -maxdepth 3 \
    \( -iname "*shader*" -o -iname "*graphitecache*" -o -iname "*gpucache*" \) \
    -exec rm -rf {} + 2>/dev/null || true

ui_print ""
ui_print "- GPU Cache Cleared ..."
ui_print ""

ui_print "Driver installed Successfully"
sleep 1.25

ui_print ""
ui_print "All done, Please REBOOT device"
ui_print ""
ui_print "BY: @VEKT0R_87"
ui_print ""
EOF

echo "Packing driver files into Magisk/KSU module ..." $'\n'

chmod 0755 "$meta/update-binary"
chmod 0755 customize.sh
chmod 0755 uninstall.sh

zip -r "$workdir/$ZIP_FILE_MAGISK" * &> /dev/null

if [[ ! -f "$workdir/$ZIP_FILE_MAGISK" ]]; then
    echo -e "${red}Error: Zipping driver files failed.${nocolor}"
    exit 1
else
    [ -t 1 ] && clear || true

    echo " Its time to create Turnip build for EMULATOR"

    [ -t 1 ] && sleep 0.25 || true

    cd "$workdir"

# Create meta.json file for turnip emulator
 cat <<EOF > "$META_FILE"
{
  "schemaVersion": 1,
  "name": "Freedreno Turnip Driver ${mesa_ver}-gcc",
  "description": "Compiled using Android GCC (AmanoTeam)",
  "author": "v3kt0r-87",
  "packageVersion": "3",
  "vendor": "Mesa3D",
  "driverVersion": "Vulkan 1.3/4",
  "minApi": 34,
  "libraryName": "vulkan.turnip.so"
}
EOF

# Zip the turnip .so file and meta.json file
    if ! zip "$workdir/$ZIP_FILE_EMULATOR" "$DRIVER_FILE" "$META_FILE" &> /dev/null; then
        echo -e "${red}Error: Zipping driver files failed.${nocolor}"
        exit 1
    fi

    [ -t 1 ] && clear || true

    echo -e "$green Build Finished :). $nocolor" $'\n'
    echo -e "$green-All done, you can take your drivers from here:$nocolor" $'\n'
    echo -e "Magisk-KSU Module : $workdir/$ZIP_FILE_MAGISK" $'\n' 
    echo -e "Emulator : $workdir/$ZIP_FILE_EMULATOR" $'\n'
    echo -e "Turnip Driver : $workdir/$DRIVER_FILE" $'\n'

    # Cleanup 
    rm -f "$META_FILE"

fi
