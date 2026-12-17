ROOT_DIR=$PWD
WASM_DIR=$ROOT_DIR/wasm
OUTPUT="$WASM_DIR/videoStabilizer.js"

# generates vid.stab/build/libvidstab_version.h
cmake -S vid.stab -B vid.stab/build -DCMAKE_BUILD_TYPE=Release

FLAGS=(
	# Sources
	vidstab.c
	vid.stab/src/boxblur.c
	vid.stab/src/cpudetect.c
	vid.stab/src/frameinfo.c
	vid.stab/src/lensdistortion.c
	vid.stab/src/lensmap.c
	vid.stab/src/libvidstab.c
	vid.stab/src/localmotion2transform.c
	vid.stab/src/motiondetect.c
	vid.stab/src/motiondetect_dispatch.c
	vid.stab/src/serialize.c
	vid.stab/src/transform.c
	vid.stab/src/transformfixedpoint.c
	vid.stab/src/transformtype.c
	vid.stab/src/vsvector.c
	-Ivid.stab/build

	# Threads
	-DUSE_OMP=1 -fopenmp=libomp -pthread

	# (openmp issue?) runtime hangs when pool size is not pre-defined
	# see detectInit() numThreads (these must match)
	-s PTHREAD_POOL_SIZE=4

	# Emscripten
	-s EXPORTED_FUNCTIONS="[_detectInit, _detectAddFrame, _transform, _malloc]"
	-s EXPORTED_RUNTIME_METHODS="[ccall, FS, HEAPU8, HEAPF64, HEAPU32]"
	-s INCOMING_MODULE_JS_API="[locateFile, mainScriptUrlOrBlob, printErr, stdout]"
	-s EXIT_RUNTIME=1    # fixes flush on FS.quit()

	# Performance
	# debug: -s ASSERTIONS=1 -Og -g
	-s ASSERTIONS=0 -O3 -msimd128
	-flto                # makes perf difference esp. on 1920x1080 detection
	-s MALLOC=mimalloc   # recommended by emscripten "larger but scales better in a multithreaded apps"

	# Memory
	-s INITIAL_MEMORY=1MB
	-s ALLOW_MEMORY_GROWTH=1
	-s GROWABLE_ARRAYBUFFERS=1
	-s MAXIMUM_MEMORY=4gb

	# Output
	-s WASM=1
	-s ENVIRONMENT=worker
	-s MODULARIZE=1
	-s EXPORT_NAME="createVidstab"
	-o $OUTPUT
)

emcc "${FLAGS[@]}"

replace()
{
	if ! grep -qF "$1" "$3"; then
		echo "$3 does not contain expected $1"
		exit 1
	fi
	ESCAPED_FROM=$(printf '%s\n' "$1" | sed -e 's/[]\/$*.^[]/\\&/g');
	ESCAPED_TO=$(printf '%s\n' "$2" | sed -e 's/[\/&]/\\&/g');
	sed -i -e "s/$ESCAPED_FROM/$ESCAPED_TO/g" $3
}

# Modifies Module.stdout API as function(buffer, offset, length)
replace "for(var i=0;i<length;i++)try{output(buffer[offset+i])}catch(e){throw new FS.ErrnoError(29)}" \
	"let i = length;try{output(buffer, offset, length)}catch(e){throw new FS.ErrnoError(29)}" \
	$OUTPUT