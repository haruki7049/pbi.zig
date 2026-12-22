# pbi.zig

Playback Backend Interface via pure ziglang

pbi plays interleaved 32-bit floating-point samples through the audio output of the system. It is written in Pure Zig: no C library is linked, so it cross-compiles without a C toolchain. It started as the playback helper of [lightmix](https://github.com/haruki7049/lightmix).

## Backends

The backend is chosen for the target operating system at compile time:

| Target | Backend |
| :--- | :--- |
| Linux | A PulseAudio server (which also reaches PipeWire through `pipewire-pulse`), and ALSA when no server accepts the client |
| macOS | CoreAudio (AudioQueue) |
| Windows | WinMM |
| Others | None: `play` returns `error.UnsupportedPlatform` |

On Linux, the environment variable `PBI_PLAY_BACKEND=pulseaudio` or `alsa` chooses one of the two. It is read from the environment the process started with.

## How to use

First, add pbi to the `.dependencies` of your `build.zig.zon`. Run this in the directory of your package, with the tag of the release you want (the releases are listed on GitHub):

```bash
zig fetch --save https://github.com/haruki7049/pbi.zig/archive/refs/tags/0.1.0.tar.gz
```

It adds a `.pbi` entry with the `.url` and the `.hash` of the archive.

Then, in `build.zig`, import pbi from `build.zig.zon` using `b.dependency()`:

```zig
const pbi = b.dependency("pbi", .{});

const exe_mod = b.createModule(.{
    .root_source_file = b.path("src/main.zig"),
    .target = target,
    .optimize = optimize,
});
exe_mod.addImport("pbi", pbi.module("pbi")); // Add pbi to your library or executable module.
```

## Playing samples

```zig
const std = @import("std");
const pbi = @import("pbi");

pub fn main(init: std.process.Init) !void {
    // Half a second of a 440 Hz sine tone, mono.
    var samples: [22050]f32 = undefined;
    for (&samples, 0..) |*sample, i| {
        const t = @as(f32, @floatFromInt(i)) / 44100.0;
        sample.* = 0.5 * @sin(t * 440.0 * 2.0 * std.math.pi);
    }

    try pbi.Selected.play(init.gpa, init.io, .{
        .samples = &samples,
        .sample_rate = 44100,
        .channels = 1,
    }, .{ .application_name = "my-app" });
}
```

- `pbi.Buffer`: the samples (interleaved `f32`), the sample rate and the channel count. The samples are only read and are not clamped.
- `pbi.Selected.play(allocator, io, buffer, options)`: plays the buffer and blocks until playback completes.
- `pbi.PlayOptions`: `application_name` (default `"pbi"`) and `media_name` (default `null`, which uses `application_name`). The PulseAudio backend sends them to the server; the other backends ignore them. A name longer than 512 bytes returns `error.NameTooLong`.
- `pbi.outputChannels(io, sample_rate, options)`: the channel counts (`pbi.ChannelRange`) the output device accepts, or `null` when the backend converts channels itself (a PulseAudio or PipeWire server, CoreAudio and WinMM).

## License

[MIT](./LICENSE)
