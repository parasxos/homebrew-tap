# Homebrew tools for macOS

## [Rattle ARM64](https://github.com/parasxos/rattle-arm64)

Compile and run Rattle on Apple Silicon. You need macOS 26 or newer, Homebrew and the Xcode Command Line Tools.

```sh
brew install parasxos/tap/rattle-arm64
```

Try the included example. It prints `Hello from ARM64`.

```sh
sample="$(brew --prefix rattle-arm64)/libexec/examples/hello.rt"
rattle-mac "$sample" -o "$(mktemp -d)/hello" --run
```

[Mac guide](https://github.com/parasxos/rattle-arm64/blob/main/macos/package/dev/README.md) · [Browser demo](https://parasxos.github.io/rattle-arm64/#demo) · [Source and proof scope](https://github.com/parasxos/rattle-arm64)

### Optional tests for Maraca

Run these commands from the root of a standalone Maraca binary starter you trust.

```sh
brew install parasxos/tap/rattle-mac-test
rattle-mac-test
```

Homebrew installs `rattle-arm64` if needed. The runner reuses its compiler and runs tests without checking proofs. [Maraca guide](https://github.com/parasxos/rattle-arm64/blob/main/community/maraca/README.md)

## [Apple Mail MCP](https://github.com/parasxos/apple-mail-mcp)

Search and manage messages in Apple Mail through a local MCP server.

```sh
brew install parasxos/tap/apple-mail-mcp
```

Follow the [Apple Mail MCP setup guide](https://github.com/parasxos/apple-mail-mcp#readme) to configure access.
