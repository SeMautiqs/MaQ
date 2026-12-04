# Building AutoQ 2.0 on macOS (Apple silicon)

`make release` of AutoQ (commit `7eed39a`) fails on macOS: the ANTLR4 C++ runtime is
looked up with `brew --prefix antlr4-cpp-runtime`, and the bundled `libz3.a` was built
against an old libc++ and does not link with current ones. These are the steps used for
the comparison of the paper (MacBook Air, Apple M5, macOS 26.6), without Homebrew.

1. Toolchain (micromamba):

       micromamba create -n autoq -c conda-forge cmake make cxx-compiler "libboost-devel<1.90"
       micromamba activate autoq

2. ANTLR 4.13.2 C++ runtime, installed in `~/antlr4-cpp`, and a fake `brew` that
   reports it:

       git clone --depth 1 -b 4.13.2 https://github.com/antlr/antlr4 ~/antlr4src
       cmake -S ~/antlr4src/runtime/Cpp -B ~/antlr4src/build -DCMAKE_BUILD_TYPE=Release \
             -DCMAKE_INSTALL_PREFIX=$HOME/antlr4-cpp -DANTLR_BUILD_CPP_TESTS=OFF
       cmake --build ~/antlr4src/build -j8 && cmake --install ~/antlr4src/build
       mkdir -p ~/autoq-shim && printf '#!/bin/sh\necho %s\n' "$HOME/antlr4-cpp" > ~/autoq-shim/brew
       chmod +x ~/autoq-shim/brew

3. Z3 4.12.6 (the version bundled with AutoQ) as a static library. Three typos in unused
   templates must be fixed for recent versions of clang:

       git clone --depth 1 -b z3-4.12.6 https://github.com/Z3Prover/z3 ~/z3src
       sed -i '' 's/v\.m_matrix\.get(v\.m_row, v\.m_col)/v.m_matrix.get_elem(v.m_row, v.m_col)/' ~/z3src/src/math/lp/static_matrix.h
       sed -i '' 's/c\.m_low_bound/c.m_lower_bound/' ~/z3src/src/math/lp/column_info.h
       sed -i '' 's/A\.get_value_of_column_cell(col)/A.get_val(col)/' ~/z3src/src/math/lp/static_matrix_def.h
       cmake -S ~/z3src -B ~/z3src/build -DCMAKE_BUILD_TYPE=Release -DZ3_BUILD_LIBZ3_SHARED=OFF \
             -DZ3_BUILD_TEST_EXECUTABLES=OFF -DZ3_BUILD_EXECUTABLE=OFF
       cmake --build ~/z3src/build -j8

4. AutoQ, linked with that Z3:

       git clone https://github.com/fmlab-iis/AutoQ ~/AutoQ && cd ~/AutoQ && git checkout 7eed39a
       sed -i '' "s|\${CMAKE_CURRENT_SOURCE_DIR}/../libz3.a|$HOME/z3src/build/libz3.a|" src/CMakeLists.txt
       mkdir build && cd build
       PATH=~/autoq-shim:$PATH cmake -DCMAKE_BUILD_TYPE=Release ..
       PATH=~/autoq-shim:$PATH make autoq -j8

The binary is `~/AutoQ/build/cli/autoq`; pass it to `evaluate-native.sh` in the variable
`AUTOQ`, or directly to `maqsharp/perf/compare_autoq.py`.
