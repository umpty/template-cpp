# Contributing

This project follows the [umpty handbook](https://github.com/umpty/handbook). Read `process.md` there before the first change.

```sh
make check
```

runs everything CI runs: lint, tests with coverage, dependency audit. `make fmt` formats. A change is ready when `make check` passes.

## Requirements

- CMake 4.2 or newer, Ninja, git and make
- Linux: Debian or Ubuntu with LLVM 22 in the package archive, which Ubuntu 26.04 has. Elsewhere install LLVM 22 with clang-tidy, lld and libc++, and point `LLVM_ROOT` at it
- macOS: Xcode and [Homebrew](https://brew.sh)
- Windows: Visual Studio 2026 or newer with the C++ workload and its AddressSanitizer, and Git Bash to run make
- `make setup` installs the remaining tools
