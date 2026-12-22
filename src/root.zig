//! # pbi - Playback Backend Interface
//!
//! pbi plays interleaved 32-bit floating-point samples through the audio output of the system,
//! in Pure Zig: no C library is linked. The backend is chosen for the target operating system
//! at compile time:
//!
//! - Linux: a PulseAudio server (which also reaches PipeWire), with a fallback to ALSA. The
//!   environment variable `PBI_PLAY_BACKEND` (`pulseaudio` or `alsa`) chooses one of them.
//! - macOS: CoreAudio.
//! - Windows: WinMM.
//! - Other targets: `play` returns `error.UnsupportedPlatform`.
//!
//! This file only exposes the interface declared in `backend.zig`. See there for the
//! interface every backend implements.
//!
//! ## Example Usage
//!
//! ```zig
//! const std = @import("std");
//! const pbi = @import("pbi");
//!
//! pub fn main(init: std.process.Init) !void {
//!     var samples: [44100]f32 = undefined;
//!     for (&samples, 0..) |*sample, i| {
//!         const t = @as(f32, @floatFromInt(i)) / 44100.0;
//!         sample.* = 0.5 * @sin(t * 440.0 * 2.0 * std.math.pi);
//!     }
//!
//!     try pbi.Selected.play(init.gpa, init.io, .{
//!         .samples = &samples,
//!         .sample_rate = 44100,
//!         .channels = 1,
//!     }, .{ .application_name = "my-app" });
//! }
//! ```

const backend = @import("./backend.zig");

/// Interleaved 32-bit floating-point samples handed to a backend.
pub const Buffer = backend.Buffer;

/// The inclusive range of channel counts an output device accepts.
pub const ChannelRange = backend.ChannelRange;

/// Options passed to `play` and `outputChannels` of a backend.
pub const PlayOptions = backend.PlayOptions;

/// The backend selected for the target operating system.
pub const Selected = backend.Selected;

/// Returns the channel counts accepted by the output device for `sample_rate`, or null when the
/// selected backend does not restrict them.
pub const outputChannels = backend.outputChannels;

/// Checks at compile time that a backend declares `name` and `play` as described in `backend.zig`.
pub const assertBackend = backend.assertBackend;

test "Import tests" {
    _ = backend;
}
