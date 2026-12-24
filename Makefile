COVERAGE ?= 90
FUZZ_SECONDS ?= 60

.PHONY: check setup fmt lint test test-thread test-realtime fuzz audit lock build sbom licenses notices

llvm_version := 22
llvm_packages := $(foreach package,clang clang-format clang-tidy lld llvm,$(package)-$(llvm_version)) $(foreach package,libclang-rt libc++ libc++abi,$(package)-$(llvm_version)-dev)
packages = $(if $(LLVM_ROOT),,$(llvm_packages)) $(PACKAGES)
llvm := $(firstword $(wildcard $(LLVM_ROOT) /usr/lib/llvm-$(llvm_version) /opt/homebrew/opt/llvm@$(llvm_version) /usr/local/opt/llvm@$(llvm_version)))

osv_version := 2.8.0
osv_platform := $(shell uname -sm | tr 'A-Z ' 'a-z_' | sed 's/x86_64/amd64/; s/aarch64/arm64/')
osv_sha256_darwin_amd64 := 50661472be93586c427e9bcb285663570e1498f1fa6524e3de539cf6fe23b784
osv_sha256_darwin_arm64 := 43dae2cfd45e3ccddeef50218a098a89b35e6f72aad500b94095cea58fad3ee8
osv_sha256_linux_amd64 := 8ef2f8645e489d8801cfa658c6e7baca2a51e8972170a09e80bedd4ccb768494
osv_sha256_linux_arm64 := ec0fa80a543d7d932b9dbc2e8dab5ccf683a10ca236dde51070509bb04a43f63
osv_sha256_windows_amd64.exe := ab2fb619a98d3288f99d275e4076054abf70d0acdc79b27a88c083533d2aed47

system := $(if $(filter Windows_NT,$(OS)),Windows,$(shell uname -s))
sources := $(wildcard $(shell git ls-files --cached --others --exclude-standard $(foreach extension,c cc cpp cppm cxx h hh hpp hxx ixx m mm,'*.$(extension)')))
headers := $(filter %.h %.hh %.hpp %.hxx,$(sources))
sudo := $(if $(shell command -v sudo),sudo)
dev := dev
release := release
llvm_tools := $(llvm)/bin

ifeq ($(system),Windows)
dev := dev-msvc
release := release-msvc
osv_platform := windows_amd64.exe
else ifeq ($(system),Darwin)
export SDKROOT := $(shell xcrun --show-sdk-path)
llvm_tools := $(shell dirname "$$(xcrun --find llvm-cov)")
test-realtime fuzz: export CC := $(llvm)/bin/clang
test-realtime fuzz: export CXX := $(llvm)/bin/clang++
else
export CC := $(llvm)/bin/clang
export CXX := $(llvm)/bin/clang++
export CXXFLAGS := -stdlib=libc++
export LDFLAGS := -fuse-ld=lld
build: export LDFLAGS := -fuse-ld=lld -static-libstdc++ -static-libgcc
endif

osv := build/tools/osv-scanner_$(osv_version)_$(osv_platform)

check: lint test audit

setup: $(osv)
ifeq ($(system),Darwin)
	brew list llvm@$(llvm_version) > /dev/null 2>&1 || brew install llvm@$(llvm_version)
else ifeq ($(system),Linux)
	test -z "$(strip $(packages))" || dpkg --status $(packages) > /dev/null 2>&1 || { $(sudo) apt-get update && $(sudo) apt-get install --yes --no-install-recommends $(packages); }
endif

$(osv):
	mkdir -p $(@D)
	curl --fail --silent --show-error --location --output $@.download https://github.com/google/osv-scanner/releases/download/v$(osv_version)/osv-scanner_$(osv_platform)
	cmake -E sha256sum $@.download | grep -q '^$(osv_sha256_$(osv_platform)) '
	chmod +x $@.download
	mv $@.download $@

fmt:
	$(llvm)/bin/clang-format -i $(sources)

lint:
ifneq ($(system),Windows)
	$(llvm)/bin/clang-format --dry-run --Werror $(sources)
endif
	! grep -nE 'NOLINT' $(sources) | grep -vE 'NOLINT(NEXTLINE|BEGIN|END)?\([a-z][a-zA-Z0-9.,-]*\): .'
	cmake --preset $(dev)
	cmake --build --preset $(dev)
ifneq ($(system),Windows)
	$(llvm)/bin/run-clang-tidy -clang-tidy-binary $(llvm)/bin/clang-tidy -quiet -p build/$(dev) $(filter-out $(headers),$(sources))
	$(if $(headers),printf '%s\n' $(headers) | xargs -P 8 -I {} $(llvm)/bin/clang-tidy -quiet -p build/$(dev) {})
endif

test:
	cmake --preset $(dev)
	cmake --build --preset $(dev)
	cmake -E rm -rf build/$(dev)/profiles
	ctest --preset $(dev)
ifneq ($(system),Windows)
	cmake -D LLVM_COV=$(llvm_tools)/llvm-cov -D LLVM_PROFDATA=$(llvm_tools)/llvm-profdata -D BUILD=build/$(dev) -D FLOOR=$(COVERAGE) -P cmake/coverage.cmake
endif

test-thread:
ifneq ($(system),Windows)
	cmake --preset thread
	cmake --build --preset thread
	ctest --preset thread
endif

test-realtime:
ifneq ($(system),Windows)
	cmake --preset realtime
	cmake --build --preset realtime
	ctest --preset realtime
endif

fuzz:
	cmake --preset fuzz
	cmake --build --preset fuzz
	test -d build/fuzz/fuzzers
	set -e; for target in build/fuzz/fuzzers/*; do \
		mkdir -p "build/fuzz/corpus/$${target##*/}"; \
		"$$target" -max_total_time=$(FUZZ_SECONDS) -artifact_prefix=build/fuzz/ "build/fuzz/corpus/$${target##*/}" $$(find fuzz -type d -path "*/$${target##*/}"); \
	done

audit: $(osv)
	cmake --preset $(dev)
	cmake -D BUILD=build/$(dev) -D FORMAT=osv -D OUTPUT=build/$(dev)/osv-scanner.json -P cmake/inventory.cmake
	test ! -f build/$(dev)/osv-scanner.json || $(osv) scan source $(if $(wildcard osv-scanner.toml),--config osv-scanner.toml) --lockfile osv-scanner:build/$(dev)/osv-scanner.json
	$(MAKE) licenses
	bash .github/notices.sh build/sbom/NOTICES < build/sbom/shipped.tsv

licenses:
	cmake --preset $(release) -B build/sbom -D BUILD_TESTING=OFF
	cmake -D BUILD=build/sbom -D FORMAT=licenses -D OUTPUT=build/sbom/licenses.tsv -P cmake/inventory.cmake
	bash .github/licenses.sh build/sbom/shipped.tsv < build/sbom/licenses.tsv

lock:
	@true

build:
	cmake --preset $(release)
	cmake --build --preset $(release)
	ctest --preset $(release)
	cmake -E rm -rf dist
	cmake --install build/$(release) --config Release --prefix dist --strip
	test ! -d dist/bin || { mv dist/bin/* dist/ && rmdir dist/bin; }

sbom:
	cmake --preset $(release) -B build/sbom -D BUILD_TESTING=OFF
	cmake -D BUILD=build/sbom -D FORMAT=cyclonedx -D OUTPUT=dist -P cmake/inventory.cmake

notices: licenses
	@test -d build/$(release)$(if $(filter Windows,$(system)),,/maps) || { echo "run make build first" >&2; exit 1; }
ifeq ($(system),Windows)
	find dist -name '*.exe' -o -name '*.dll' 2> /dev/null > build/sbom/programs || true
	test ! -s build/sbom/programs && : > build/sbom/runtime.tsv || printf 'msvc\t-\tLicenseRef-Microsoft-Visual-Studio\t-\t\n' > build/sbom/runtime.tsv
else
	for map in build/$(release)/maps/*; do \
		test -z "$$(find dist -type f -name "$${map##*/}" 2> /dev/null)" || echo "$$map"; \
	done > build/sbom/programs
	tr '\n' '\0' < build/sbom/programs | xargs -0 bash .github/runtime.sh > build/sbom/runtime.tsv
endif
	test -s build/sbom/programs || : > build/sbom/shipped.tsv
	cat build/sbom/shipped.tsv build/sbom/runtime.tsv | bash .github/notices.sh NOTICES

-include project.mk
