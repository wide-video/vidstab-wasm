# Emscripten
git clone --depth=1 --branch main https://github.com/emscripten-core/emsdk/
(cd emsdk && ./emsdk install 7.0.5)
(cd emsdk && ./emsdk activate 7.0.5)
source ./emsdk/emsdk_env.sh

# vid.stab
git clone --depth=1 --branch wide.video https://github.com/wide-video/vid.stab

mkdir wasm -p

# build vidstab
./build-vidstab.sh