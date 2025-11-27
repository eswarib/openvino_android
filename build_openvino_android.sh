#!/bin/bash
set -e

# ===== CONFIGURATION =====
WORK_DIR=/disc2/gitcode-personal/openvino_android
INSTALL_DIR=$WORK_DIR/install
NDK_VERSION=r25c
NDK_ZIP=android-ndk-$NDK_VERSION-linux.zip
NDK_URL=https://dl.google.com/android/repository/$NDK_ZIP
ANDROID_ABI=arm64-v8a
ANDROID_API=29

OPENCV_VERSION=4.10.0
OPENCV_ZIP=opencv-$OPENCV_VERSION-android-sdk.zip
OPENCV_URL=https://github.com/opencv/opencv/releases/download/$OPENCV_VERSION/$OPENCV_ZIP
# =========================

mkdir -p "$WORK_DIR"
cd "$WORK_DIR"

echo "=== Cleaning old directories ==="
rm -rf openvino openvino_contrib build ndk install opencv-$OPENCV_VERSION-android-sdk

echo "=== Installing dependencies ==="
sudo apt update
sudo apt install -y git cmake ninja-build python3 unzip build-essential wget

echo "=== Downloading Android NDK $NDK_VERSION ==="
if [ ! -d "$WORK_DIR/ndk" ]; then
    wget "$NDK_URL" -O "$NDK_ZIP"
    unzip -q "$NDK_ZIP"
    mv android-ndk-$NDK_VERSION ndk
fi
export ANDROID_NDK="$WORK_DIR/ndk"

echo "=== Downloading OpenCV Android SDK $OPENCV_VERSION ==="
if [ ! -d "$WORK_DIR/opencv-$OPENCV_VERSION-android-sdk" ]; then
    wget "$OPENCV_URL" -O "$OPENCV_ZIP"
    unzip -q "$OPENCV_ZIP"
fi
export OpenCV_DIR="$WORK_DIR/opencv-$OPENCV_VERSION-android-sdk/sdk/native/jni"

echo "=== Cloning OpenVINO repositories ==="
git clone https://github.com/openvinotoolkit/openvino.git
git clone https://github.com/openvinotoolkit/openvino_contrib.git

echo "=== Updating submodules (pugixml, etc.) ==="
cd openvino
git submodule update --init --recursive
cd "$WORK_DIR"

echo "=== Creating build directory ==="
mkdir -p build
cd build

echo "=== Configuring CMake for Android ARM64 with OpenCV ==="
cmake -GNinja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$ANDROID_ABI" \
  -DANDROID_PLATFORM="$ANDROID_API" \
  -DANDROID_STL=c++_shared \
  -DBUILD_java_api=ON \
  -DENABLE_SAMPLES=ON \
  -DENABLE_TESTS=OFF \
  -DENABLE_PYTHON=OFF \
  -DENABLE_INTEL_MYRIAD=OFF \
  -DENABLE_INTEL_GNA=OFF \
  -DENABLE_INTEL_CPU=OFF \
  -DENABLE_ACL=OFF \
  -DENABLE_ARM_COMPUTE=OFF \
  -DOpenCV_DIR="$OpenCV_DIR" \
  -DENABLE_OPENCV=ON \
  -DTHREADING=SEQ \
  -DCMAKE_INSTALL_PREFIX="$INSTALL_DIR" \
  -S "$WORK_DIR/openvino"

echo "=== Building OpenVINO ==="
ninja -j$(nproc)

echo "=== Installing OpenVINO ==="
ninja install

echo "=== DONE ==="
echo "OpenVINO Android + OpenCV build installed in: $INSTALL_DIR"
echo "OpenCV SDK used from: $OpenCV_DIR"

