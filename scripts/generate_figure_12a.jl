include(joinpath(@__DIR__, "..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, Statistics, FileIO, ImageIO, Colors
include(joinpath(@__DIR__, "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);
z_short = z[1:60_000_000]

# Harmonic-refined pixel clock
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]
k, offset = measure_harmonic_offset(z_short, fs, fc, fp_clean; fft_length=2^25)
fp_refined = (fc + offset) / k

# Resample with the refined clock, then align
z_resampled = resample(z_short, fp_refined / fs)
start = find_frame_start(z_resampled, xt, yt; n=10)
z_trunc = z_resampled[start:end]

for n in [1, 2, 3, 5, 10]
    avg = average_frames(z_trunc, xt, yt, n; shift=(0, 0))
    save(joinpath("Images/Minimum_Averaging/incoherent_$(n)frames.png"), to_gray(avg))
end