<img src=".github/logo.svg" width="72" height="72" alt="">

# template-cpp

Starting point for umpty C++ projects.

The template itself is not published on Homebrew.

## Install and update

Linux and macOS:

```sh
curl -fsSL https://raw.githubusercontent.com/umpty/install/main/install.sh | sh -s -- template-cpp
```

Windows:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/umpty/install/main/install.ps1))) -Name template-cpp
```

Run the same command again to update. With Homebrew: `brew install umpty/tap/template-cpp` and `brew upgrade`.

## Usage

```sh
template-cpp
```

## Development

```sh
make check
```

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
