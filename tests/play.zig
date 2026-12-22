//! Playback test: plays a short sine tone through the backend selected for the target.
//!
//! Run it with `zig build test-play`. It needs an audio output device, so it is not part of
//! `zig build test`. It asks the device which channel counts it accepts, then plays the tone in
//! a channel count the device accepts.

const std = @import("std");
const pbi = @import("pbi");

const SAMPLE_RATE = 44100;
const FREQUENCY = 440.0;

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;
    const options: pbi.PlayOptions = .{ .application_name = "pbi-test-play" };

    // Mono where the device accepts it.
    const range = try pbi.outputChannels(io, SAMPLE_RATE, options);
    const channels: u16 = if (range) |accepted| accepted.clamp(1) else 1;
    std.log.info("backend {s}: output channels {?}, playing {d} channel(s)", .{ pbi.Selected.name, range, channels });

    // Half a second of a 440 Hz sine tone, the same in every channel.
    const frames = SAMPLE_RATE / 2;
    const samples = try allocator.alloc(f32, frames * channels);
    defer allocator.free(samples);
    for (samples, 0..) |*sample, i| {
        const t = @as(f32, @floatFromInt(i / channels)) / SAMPLE_RATE;
        sample.* = 0.5 * @sin(t * FREQUENCY * 2.0 * std.math.pi);
    }

    try pbi.Selected.play(allocator, io, .{
        .samples = samples,
        .sample_rate = SAMPLE_RATE,
        .channels = channels,
    }, options);
}
