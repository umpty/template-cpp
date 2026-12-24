# Contributing

This project follows the [umpty handbook](https://github.com/umpty/handbook). Read `process.md` there before the first change.

```sh
make check
```

runs the lint, tests and audit of CI. `make fmt` formats. A change is ready when `make check` passes.

## Requirements

- CMake 4.2 or newer, Ninja, git, make, curl, jq and openssl
- Linux: Debian or Ubuntu with LLVM 22 in the package archive, which Ubuntu 26.04 has. Elsewhere install LLVM 22 with clang-tidy, lld and libc++, and point `LLVM_ROOT` at it
- macOS: Xcode and [Homebrew](https://brew.sh)
- Windows: Visual Studio 2026 or newer with the C++ workload and its AddressSanitizer, and Git Bash to run make
- `make setup` installs the remaining tools, and on Linux the apt packages in `PACKAGES` of `project.mk`. On macOS and Windows a system library has to come with Xcode or the Windows SDK. Any other library is fetched and built with the project
