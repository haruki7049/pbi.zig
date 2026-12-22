# Agent Guidelines for `pbi.zig`

This document provides context, instructions, and conventions for AI agents (such as Antigravity, Gemini, Claude, Cursor, ChatGPT, etc.) working on the `pbi.zig` repository.

______________________________________________________________________

## 1. Project Overview

`pbi.zig` (module `pbi`, "Playback Backend Interface") plays interleaved 32-bit floating-point samples through the audio output of the system, written in Zig. It started as the playback helper of [lightmix](https://github.com/haruki7049/lightmix), which uses it for `Wave(T).play()`.

- **Architectural Principles & Scope**:
  - **Small Interface**: A backend receives a `Buffer` (interleaved `f32` samples, `sample_rate`, `channels`) and `PlayOptions`, and plays it. Sample type conversion, channel adaptation, and anything else about the audio itself belong to the caller.
  - **Backend per Target**: The backend is chosen for the target operating system at compile time (`Selected`). Every backend declares the interface described in `src/backend.zig`, and `assertBackend` checks it at compile time.
  - **Strict Property Matching**: Never resample or change the channel count of a `Buffer`. The sample rate and the channel count are handed to the system as they are; a rejected property is returned as an error. `outputChannels` lets a caller choose a channel count the device accepts.
  - **No Clamping**: Samples are not clamped or normalized; values outside `[-1.0, 1.0]` reach the system as they are.
  - **Pure Zig**: Keep the codebase free of C toolchains and C library dependencies to guarantee seamless cross-compilation. Backends use raw system calls or `extern` declarations only.
  - **Headless Builds**: `zig build` and `zig build test` must run cleanly without an audio device or a sound server. Only `zig build test-play` plays audio.
- **Target Language Version**: Zig `0.17.1`.

______________________________________________________________________

## 2. Directory Structure

- `src/`
  - `root.zig`: Library root entry point. It only exposes the declarations of `backend.zig`.
  - `backend.zig`: The backend interface (`Buffer`, `ChannelRange`, `PlayOptions`, `assertBackend`) and the selection of the backend for the target (`Selected`, `outputChannels`).
  - `backends/`: `linux.zig` (PulseAudio first, then ALSA; `PBI_PLAY_BACKEND` chooses one), `pulseaudio.zig`, `alsa.zig`, `coreaudio.zig`, `winmm.zig` and `unsupported.zig`.
- `tests/`
  - `play.zig`: The program `zig build test-play` runs. It plays a short tone through `Selected`.
- `build.zig` & `build.zig.zon`: Build definition script and package metadata.
- `flake.nix` & `shell.nix`: Nix development shell configurations.

______________________________________________________________________

## 3. Mandatory Commands & Verification Workflow

Before marking any task as complete, AI agents **MUST** execute the relevant commands below and verify clean execution:

| Task | Command | Description |
| :--- | :--- | :--- |
| **Run All Tests** | `zig build test` | Executes the unit tests and compiles the playback test program |
| **Check Code Formatting** | `zig fmt --check .` | Verifies code formatting without modifying files |
| **Format Code** | `zig fmt .` | Auto-formats all Zig code in the repository |
| **Generate Documentation** | `zig build docs` | Builds API documentation to check for doc errors |
| **Build Library** | `zig build` | Builds the library and default artifacts |
| **Run Playback Tests** | `zig build test-play` | Plays audio through `Selected`; needs an audio output device, so run it only where one exists (CI provides a virtual one) |

A change to a backend of another operating system can be compiled with `zig build test -Dtarget=<target>` (for example `x86_64-windows` or `aarch64-macos`); the run of the test binary fails on a foreign host, but compile errors are reported first.

______________________________________________________________________

## 4. Coding & Documentation Guidelines

### Language Policy for Comments

- **ALL comments MUST be in English.**
  - Documentation comments (`///` and `//!`) must be written in English.
  - Regular inline comments (`//`) must also be in English.

### Formatting & Code Style

- **Formatter**: Always format Zig files with `zig fmt .` prior to finishing changes.
- **Naming Conventions**:
  - `camelCase` for functions and variables.
  - `PascalCase` for structs, unions, enums, and type-generating functions.
  - `SCREAMING_SNAKE_CASE` for constants.
- **Indentation**: 4 spaces (enforced automatically by `zig fmt`).

### Memory Management & Safety

- **Deallocation**: Any type that allocates memory **must** provide a `deinit()` method.
- **Ownership**: Document buffer ownership clearly in function docstrings. A backend only reads the `Buffer`.
- **Leak Checking**: Always test dynamic allocations with `std.testing.allocator`.
- **Resource Cleanup**: Use `defer` and `errdefer` appropriately to ensure proper cleanup on early returns or errors.

______________________________________________________________________

## 5. Git & Release Conventions

### Pull Request Titles

Follow the conventional commits format:

- `feat:` New backend or API capability.
- `fix:` Bug fix.
- `docs:` Documentation improvements or comment updates.
- `test:` Test coverage additions.
- `refactor:` Code refactoring without changing external functionality.
- `perf:` Performance optimizations.

### Branching & Pull Request Workflow

- **Dedicated Branches**: Always create and work on a dedicated branch (e.g., `feat/oss-backend` or `fix/alsa-leak`). Do not commit directly to `main`.
- **Pushing**: Agents may push new commits to their own topic branch without confirmation when instructed by the user or when creating or updating a pull request. Rewriting pushed history (amending or rebasing pushed commits and force-pushing) and pushing to `main` need explicit user approval.
- **PR Creation**: Create PRs using `gh pr create`. Reference issues in the body using standard keywords (e.g., `Closes #12`).
- **No Issue Numbers in Commit Messages**: Do not include issue numbers (e.g. `(#12)` or `#12`) anywhere in a commit message, summary or body, or in a PR title. Squash merges copy every commit message into `main`, so a `Closes #12` in a commit body can close an issue the PR was never meant to close. Link issues only from the PR description. The ` (#N)` suffix GitHub appends to a squash-merge summary is the one exception.
- **No Session Links**: Do not include AI session URLs or other internal session identifiers (e.g. a `Claude-Session:` trailer) in commit messages, PR descriptions, issues, or comments. Such links are not accessible from outside the private session, so publishing them in this public repository serves no purpose and only confuses readers. A `Co-Authored-By:` trailer is fine. Exception: if the user explicitly states the session is public and instructs the agent to include its URL, doing so is allowed.
- **PR Merge Prohibition**: **NEVER MERGE Pull Requests**, including enabling auto-merge (`gh pr merge --auto`). PRs must remain open for maintainer review. Merging is strictly reserved for human maintainers unless the user explicitly commands the agent to merge a specific PR.

### Versioning and Releasing

The full procedure is in `CONTRIBUTING.md` ("Versioning and Releasing").

- Use Semantic Versioning **without** a `v` prefix (e.g., `1.0.0`, not `v1.0.0`). `version` in `build.zig.zon` is the single source of truth.
- Before `1.0.0`, `minor` carries breaking changes, new features and new error set members, and `patch` carries fixes and changes without an effect on the public API. Every `0.x` release is a pre-release.
- A release is made by merging a pull request that only changes `version` in `build.zig.zon`, titled `feat(pbi version): Bump up to X.Y.Z`. The `Release` workflow creates the tag and the GitHub Release. **Never create a tag or a release by hand**, and only prepare a version bump pull request when the user asks for it.
- For a release with breaking changes, draft the migration guide for the release body when the user asks for it, and leave it to the maintainer to review and publish. Do not store it in the repository.

______________________________________________________________________

## 6. Agent Behavioral Rules

1. **Verify Before Declaring Success**: Never claim a feature or fix is complete without running `zig build test` and `zig fmt --check .`.
1. **No Symptom Swallowing**: Fix root causes of failing tests; never comment out assertions or swallow error returns.
1. **Preserve English Comment Rule**: Ensure any new code comments or documentation additions strictly adhere to the English language requirement.
1. **Strict PR Merge Prohibition**: Always leave created Pull Requests open. Never attempt to merge a Pull Request, or enable auto-merge on it (`gh pr merge --auto`), unless explicitly instructed by the user.
1. **No Unsolicited Actions on Other Branches/PRs**: Never modify, rebase, or resolve conflicts on PRs or branches without explicit user instructions.
1. **Preserve Headless Execution**: Ensure `zig build` and `zig build test` run cleanly in headless environments without physical audio devices or sound daemons.
1. **Preserve Pure Zig**: Avoid introducing C source files, C library dependencies, or external non-Zig toolchain dependencies.
