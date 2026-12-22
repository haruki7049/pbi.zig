# Contributing to pbi.zig

Thank you for your interest in contributing to pbi.zig! This document provides guidelines and information for contributors.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Project Philosophy & Scope](#project-philosophy--scope)
- [Getting Started](#getting-started)
- [Development Environment](#development-environment)
- [How to Contribute](#how-to-contribute)
- [Coding Guidelines](#coding-guidelines)
- [Testing](#testing)
- [Submitting Changes](#submitting-changes)
- [Versioning and Releasing](#versioning-and-releasing)
- [Documentation](#documentation)

## Code of Conduct

See [CODE_OF_CONDUCT.md](./CODE_OF_CONDUCT.md). We use [Contributor Covenant](https://www.contributor-covenant.org/version/2/0/code_of_conduct.html).

## Project Philosophy & Scope

Before contributing new features, please understand the principles of `pbi.zig`:

1. **Small Interface**:
   A backend receives a `Buffer` (interleaved `f32` samples, the sample rate and the channel count) and `PlayOptions`, and plays it. Converting sample types, adapting channels and anything else about the audio belong to the caller (for example lightmix's `Wave(T).play()`).
1. **Backend per Target**:
   The backend is chosen for the target operating system at compile time. Every backend declares the interface described in `src/backend.zig`, and `assertBackend` checks it at compile time.
1. **Strict Property Matching**:
   No hidden resampling or channel conversion. The sample rate and the channel count of a `Buffer` are handed to the system as they are, and a rejected property is returned as an error. `outputChannels` tells a caller which channel counts the device accepts.
1. **No Clamping**:
   Samples are not clamped or normalized; values outside `[-1.0, 1.0]` reach the system as they are.
1. **Pure Zig (Zero C Dependencies)**:
   Backends use raw system calls or `extern` declarations only, so the library cross-compiles without C toolchains or host SDKs.
1. **Headless Builds**:
   `zig build` and `zig build test` never need an audio device or a sound server. `zig build test-play` is the only step that plays audio.

## Getting Started

1. **Fork the repository** on GitHub
1. **Clone your fork** locally:
   ```bash
   git clone https://github.com/YOUR_USERNAME/pbi.zig.git
   cd pbi.zig
   ```
1. **Set up the development environment** (see below)
1. **Create a new branch** for your work:
   ```bash
   git checkout -b feature/your-feature-name
   ```

## Development Environment

### Required Tools

- **Zig 0.17.1** - This project tracks Zig's minor version
- **Git** for version control

### Optional but Recommended

- **Nix** (with flakes enabled) for reproducible development environment
- **direnv** for automatic environment loading
- **An audio output device** for `zig build test-play`

### Setup with Nix

If you have Nix with flakes:

```bash
# Automatic setup with direnv
echo "use flake" > .envrc
direnv allow

# Or manually enter the dev shell
nix develop
```

### Setup without Nix

1. Install Zig 0.17.1 from [ziglang.org](https://ziglang.org/download/)
1. Verify installation:
   ```bash
   zig version  # Should show 0.17.1
   ```

### Building and Testing

```bash
# Run all tests
zig build test

# Build the library
zig build

# Generate documentation
zig build docs

# Play a short tone (needs an audio output device)
zig build test-play
```

## How to Contribute

### Types of Contributions

We welcome:

- **Bug fixes** - Fix issues in the interface or a backend
- **New backends** - Support more operating systems or audio systems
- **Documentation** - Improve docs, comments, or README files
- **Tests** - Add test coverage for existing functionality

### Finding Something to Work On

- Check the [issue tracker](https://github.com/haruki7049/pbi.zig/issues) for open issues
- Propose new features by opening an issue first

## Coding Guidelines

### General Principles

1. **Clarity over cleverness** - Write code that's easy to understand
1. **Type safety** - Leverage Zig's type system for compile-time safety
1. **Memory safety** - Properly manage allocations and prevent leaks
1. **Documentation** - Document public APIs and complex algorithms

### Code Style

- **Comments**: Write comments in **English**
  - Documentation comments (`///` and `//!`) must be in English
  - Regular inline comments (`//`) should also be in English
- **Formatting**: Use `zig fmt` before committing
  - Run `zig fmt .` in the project root, and `zig fmt --check .` to verify it without changing files
- **Naming**:
  - `camelCase` for functions and variables
  - `PascalCase` for types
  - `SCREAMING_SNAKE_CASE` for constants
- **Indentation**: 4 spaces (handled by `zig fmt`)

### Documentation Comments

Use documentation comments for all public APIs, with the errors a function returns:

```zig
/// Plays `buffer` through the default output device and blocks until playback completes.
///
/// ## Errors
/// Returns `Error` when no output device is available or the device rejects the format.
pub fn play(allocator: std.mem.Allocator, io: std.Io, buffer: Buffer, options: PlayOptions) !void {
    // Implementation
}
```

### Adding a Backend

1. Add a file to `src/backends/` that declares `pub const name` and `pub fn play(std.mem.Allocator, std.Io, Buffer, PlayOptions) !void`, and `pub fn outputChannels(std.Io, u32, PlayOptions)` when the device restricts channel counts. `src/backend.zig` describes the interface.
1. Select it for its target in `select` in `src/backend.zig`. `assertBackend` checks the declarations at compile time.
1. Add it to the "Import tests" of `src/backend.zig`, so that `zig build test` runs its tests on the targets where it compiles.

### Memory Management

- **Always provide `deinit` functions** for types that allocate memory
- **Document ownership** clearly in function comments: a backend only reads the `Buffer`
- **Use `defer` appropriately** in examples and tests
- **Test for memory leaks** using `std.testing.allocator`

## Testing

### Writing Tests

- **Unit tests**: Place in the same file as the code being tested. They must not need an audio device; test the protocol and the conversions without one (for example the fake PulseAudio server in `src/backends/pulseaudio.zig`).
- **Playback tests**: `tests/play.zig` is the program `zig build test-play` runs.

### Running Tests

```bash
# Run all tests
zig build test

# Show how many tests ran
zig build test --summary all

# Compile the tests of another target without running them
zig build test -Dtarget=x86_64-windows
```

`zig build test` runs the tests of the backends that compile for the host. The run step of another target fails on a foreign host, but compile errors are reported before it.

### Playback Tests

`zig build test-play` is the only step that plays audio, and it needs an audio output device. CI provides a virtual one on each operating system (a PulseAudio null sink on Linux, the built-in virtual device on macOS and a virtual audio driver on Windows), and sets `PBI_PLAY_BACKEND=pulseaudio` on Linux.

## Submitting Changes

### Before Submitting

1. **Run tests**: `zig build test`
1. **Format code**: `zig fmt .`, then check it with `zig fmt --check .` (the CI runs the check)
1. **Build the documentation**: `zig build docs`
1. **Update documentation** if needed
1. **Add tests** for new functionality

### Pull Request Process

1. **Push your branch** to your fork
1. **Open a Pull Request** against `main`
1. **Describe your changes**:
   - What problem does this solve?
   - How did you test it?
   - Any breaking changes?
1. **Respond to review feedback**
1. **Keep your PR up to date** with main

### PR Title Format

- `feat: Add new feature`
- `fix: Fix bug description`
- `docs: Update documentation`
- `test: Add tests for X`
- `refactor: Improve code structure`
- `perf: Optimize performance of X`
- `build: Update build.zig, build.zig.zon or a dependency`
- `ci: Change a GitHub Actions workflow`
- `chore: Routine maintenance`
- `style: Change formatting without changing behavior`
- `revert: Revert an earlier change`

A pull request title must start with one of these types, with an optional scope (`feat(alsa): ...`) and `!` for a breaking change (`feat(alsa)!: ...`). The check is `.github/workflows/pr-conventional-commits-validation.yml`.

## Versioning and Releasing

### Versioning

This project follows [Semantic Versioning](https://semver.org/). The `version` in `build.zig.zon` is the single source of truth for the version, and the tag and the GitHub Release have the same name. Zig accepts only a full version (`0.1.0`, `1.0.0-rc.1`), so use `{major}.{minor}.{patch}` or `{major}.{minor}.{patch}-{preRelease}` and don't prefix it with `v`: `1.0.0`, not `v1.0.0`. Build metadata (`+...`) is not used.

#### Before 1.0.0 (`0.x`)

Semantic Versioning allows anything to change in a `0.x` version. Until `1.0.0`, `minor` carries every change that a caller can notice, and `patch` carries the rest:

| Change | Release |
| --- | --- |
| Removing or changing a public declaration, a function signature, a type, or behavior that callers rely on (a pull request marked with `!`) | minor |
| Requiring a newer Zig minor version (`minimum_zig_version` in `build.zig.zon`) | minor |
| Adding a public declaration, a function, or a field with a default (`feat`) | minor |
| Adding a member to a public error set | minor |
| Fixing a bug without changing the documented behavior (`fix`) | patch |
| A change without an effect on the public API (`docs`, `test`, `refactor`, `perf`, `build`, `ci`, `chore`) | patch |

Adding a member to an error set breaks a `switch` over it that has no `else` prong, so it goes to `minor` as well.

Every `0.x` release is marked as a pre-release on GitHub, and so is every version with a pre-release part, for example `1.0.0-rc.1`.

#### From 1.0.0

The usual rules apply: a change in the first row above, or raising `minimum_zig_version`, is a `major` release; a `feat` or a new error set member is a `minor` release; the rest is a `patch` release.

### Releasing

A release is made by merging a change of `version` in `build.zig.zon` to `main`. A workflow (`.github/workflows/release.yml`) does the rest.

#### Before releasing

- The CI is green on the latest commit of `main`.
- Every change that should be in the release is merged.
- The breaking changes are listed: pull requests marked with `!`.
- The migration guide is drafted when there are breaking changes (see "Migration guide").

#### Steps

1. Choose the version following the table in "Versioning". Use a pre-release version for a release candidate, for example `1.0.0-rc.1` (then `1.0.0-rc.2`, and so on).
1. Open a pull request that only changes `version` in `build.zig.zon`, with the title `feat(pbi version): Bump up to X.Y.Z`, and merge it. See "Pull Request Process" for the conventions.
1. The workflow reads the version and checks that it is valid. If a tag with that name already exists, it stops. Otherwise it runs `zig build test` and `zig build`, creates the tag on the merged commit, and creates the GitHub Release with the generated "What's Changed" notes. The release is marked as a pre-release for a `0.x` version and for a version that contains `-`.
1. Check the workflow run in the Actions tab, and check the new release.
1. Add the migration guide to the release when there are breaking changes.

A change of `build.zig.zon` that does not change `version` (for example an update of a dependency) also starts the workflow, and it does nothing, because the tag of that version already exists.

#### Migration guide

For a release with breaking changes, add a section with the breaking changes and the migration steps to the release body. It is not stored in the repository.

1. Collect the breaking changes: the pull requests marked with `!`. Read each pull request, because its description has the details.
1. An AI assistant drafts the guide, and the maintainer reviews it before it is published. For each breaking change it says what changed, who is affected, and how to migrate, with a before and an after example when a signature or a behavior changed. The changes that callers meet at compile time come first, then the changes in behavior.
1. Add the guide after the workflow created the release. The workflow writes only the generated notes, and these commands keep them. They write three files, so run them in a temporary directory outside the repository (`cd "$(mktemp -d)"`), or the files stay in the working tree as untracked files:

```bash
version=X.Y.Z # the version of the release, for example 0.2.0
gh release view "$version" --json body --jq .body > generated.md
# write the reviewed migration guide to migration.md, then:
{ cat migration.md; echo; cat generated.md; } > body.md
gh release edit "$version" --notes-file body.md
```

#### Undoing a release

If a release was created by mistake, delete it together with its tag, then fix the problem and merge a new change:

```bash
version=X.Y.Z # the version of the release to undo, for example 0.2.0
gh release delete "$version" --cleanup-tag --yes
```

Do not reuse a version whose contents may already have been fetched by others: publish the next version instead.

#### If the workflow fails

Open the failed run in the Actions tab and read the error.

- The version is not valid: fix `version` in a new pull request.
- The tests failed: fix the problem on `main` first.
- The tag or the release could not be created: check the workflow permissions in the repository settings (Settings, Actions, General) and the rules that protect branches and tags, because they can stop a workflow from creating a tag.

After fixing the cause, run the workflow again from the Actions tab on `main` ("Run workflow"). It does nothing if the version is already released.

## Documentation

1. **API Documentation** - Document all public functions, types, and constants
1. **README** - Keep README.md up to date with new features
1. **Build-time Docs** - Run `zig build docs` to generate API docs

## Questions?

If you have questions:

- **Open an issue** for discussion
- **Check existing issues** and PRs

## License

By contributing to pbi.zig, you agree that your contributions will be licensed under the [MIT License](./LICENSE).
