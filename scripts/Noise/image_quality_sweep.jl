include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, Random, JLD2
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 60 million samples for pixel clock estimation
z_short = z[1:60_000_000]  

# Show image quality against SNR using clean clock and alignment
snr_levels = [5, 0, -5, -7.5, -10, -15]
num_frames_to_avg_options = [10, 20, 50]

# Generate Clean Reference Image
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes = 20)[2]
k, offset = measure_harmonic_offset(z_short, fs, fc, fp_clean; fft_length=2^25)
fp_refined = (fc + offset) / k

zr_clean = resample(z_short, fp_refined / fs)
start_clean = find_frame_start(zr_clean, xt, yt; n=10)
z_trunc_clean = zr_clean[start_clean:end]
ref = average_frames(z_trunc_clean, xt, yt, 50; shift=(0,0))

oracle = quality_sweep(z_short, ref, fs, xt, yt, snr_levels, num_frames_to_avg_options; fp=fp_refined, start=start_clean, runs=1, save_dir="Images/Noise_Testing")
#=
pipeline = quality_sweep(z_short, ref, fs, xt, yt, snr_levels, num_frames_to_avg_options; runs=3)

# Store data cuz this takes forever to run
jldsave(joinpath(@__DIR__, "../..", "Results", "noise_sweep.jld2"); oracle, pipeline, snr_levels, num_frames_to_avg_options, fp_refined, start_clean)
=#