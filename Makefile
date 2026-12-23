COVERAGE ?= 90

.PHONY: check setup fmt lint test audit lock build

llvm_version := 22
llvm_packages := $(foreach package,clang clang-format clang-tidy llvm,$(package)-$(llvm_version)) libclang-rt-$(llvm_version)-dev
llvm := $(firstword $(wildcard $(LLVM_ROOT) /usr/lib/llvm-$(llvm_version) /opt/homebrew/opt/llvm@$(llvm_version) /usr/local/opt/llvm@$(llvm_version)))

osv_version := 2.8.1
osv_platform := $(shell uname -sm | tr 'A-Z ' 'a-z_' | sed 's/x86_64/amd64/; s/aarch64/arm64/')
osv_sha256_darwin_amd64 := a4c9f489224ef5e0696fb7bb4d85bacdf24b668107af0c072f91298d68662c45
osv_sha256_darwin_arm64 := 93c32a5854767fe0d99a5065ee082d9d9f62a20499b3dae2d0d7d21e62d84fe5
osv_sha256_linux_amd64 := 57f5f728d1d2e5fe74c38e9e900d3ce707316b206360cfc3a798eb997d183b1f
osv_sha256_linux_arm64 := 883a9bd165b837e92a745ec87d7a307d663420009f553d1a78415a399a7d63fc
osv_sha256_windows_amd64.exe := aa70d283726977941ff7a0f227601f763b359b68d81f24e8514e7fe7b90809af

system := $(if $(filter Windows_NT,$(OS)),Windows,$(shell uname -s))
sources := $(shell git ls-files --cached --others --exclude-standard '*.cpp' '*.hpp')
dev := dev
release := release

ifeq ($(system),Windows)
dev := dev-msvc
release := release-msvc
osv_platform := windows_amd64.exe
else ifeq ($(system),Darwin)
export SDKROOT := $(shell xcrun --show-sdk-path)
else
export CC := $(llvm)/bin/clang
export CXX := $(llvm)/bin/clang++
endif

osv := build/tools/osv-scanner_$(osv_version)_$(osv_platform)

check: lint test audit

setup: $(osv)
ifeq ($(system),Darwin)
	brew list llvm@$(llvm_version) > /dev/null 2>&1 || brew install llvm@$(llvm_version)
else ifeq ($(system),Linux)
	test -n "$(LLVM_ROOT)" || dpkg --status $(llvm_packages) > /dev/null 2>&1 || { sudo apt-get update && sudo apt-get install --yes --no-install-recommends $(llvm_packages); }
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
	cmake --preset $(dev)
	cmake --build --preset $(dev)
ifneq ($(system),Windows)
	$(llvm)/bin/run-clang-tidy -clang-tidy-binary $(llvm)/bin/clang-tidy -quiet -p build/$(dev) $(filter %.cpp,$(sources))
endif

test:
	cmake --preset $(dev)
	cmake --build --preset $(dev)
	cmake -E rm -rf build/$(dev)/profiles
	ctest --preset $(dev)
ifneq ($(system),Windows)
	COVERAGE=$(COVERAGE) cmake --build --preset $(dev) --target coverage
endif

audit: $(osv)
	cmake --preset $(dev)
	for repository in build/$(dev)/_deps/*-src/.git; do \
		printf '{"package":{"name":"%s","commit":"%s"}}\n' "$$(git --git-dir "$$repository" remote get-url origin)" "$$(git --git-dir "$$repository" rev-parse HEAD)"; \
	done | paste -sd, - | sed 's/.*/{"results":[{"packages":[&]}]}/' > build/$(dev)/osv-scanner.json
	$(osv) scan source --lockfile osv-scanner:build/$(dev)/osv-scanner.json

lock:
	@true

build:
	cmake --preset $(release)
	cmake --build --preset $(release)
	ctest --preset $(release)
	cmake -E rm -rf dist
	cmake --install build/$(release) --config Release --prefix dist --strip

-include project.mk
