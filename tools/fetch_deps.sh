#!/bin/sh
# Fetch the third-party sources the build uses into third_party/ (not committed).
# pcrecomp comes from the owner's recomp toolchain (as in the AC/BGE ports); apply
# tools/patches/pcrecomp-lift64-mewgenics.patch and pcrecomp-generate64-mewgenics.patch to it
# (git apply inside third_party/pcrecomp).
set -e
cd "$(dirname "$0")/../third_party"
mkdir -p dl stb miniz
curl -sSL -o dl/SDL3-3.2.12.tar.gz https://github.com/libsdl-org/SDL/releases/download/release-3.2.12/SDL3-3.2.12.tar.gz
tar xzf dl/SDL3-3.2.12.tar.gz
curl -sSL -o dl/glslang14.tar.gz https://github.com/KhronosGroup/glslang/archive/refs/tags/14.3.0.tar.gz
tar xzf dl/glslang14.tar.gz
curl -sSL -o dl/spirv-cross.tar.gz https://github.com/KhronosGroup/SPIRV-Cross/archive/refs/tags/vulkan-sdk-1.4.304.0.tar.gz
tar xzf dl/spirv-cross.tar.gz
curl -sSL -o dl/gl.xml https://raw.githubusercontent.com/KhronosGroup/OpenGL-Registry/main/xml/gl.xml
curl -sSL -o dl/miniz.zip https://github.com/richgel999/miniz/releases/download/3.0.2/miniz-3.0.2.zip
(cd miniz && unzip -o -q ../dl/miniz.zip)
curl -sSL -o stb/stb_dxt.h https://raw.githubusercontent.com/nothings/stb/master/stb_dxt.h
curl -sSL -o stb/bcdec.h https://raw.githubusercontent.com/iOrange/bcdec/main/bcdec.h
echo "third_party ready"
