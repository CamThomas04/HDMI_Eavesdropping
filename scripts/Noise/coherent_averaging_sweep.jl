include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, Polynomials, Random, JLD2
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 60 million samples for pixel clock estimation
z_short = z[1:60_000_000]  

# Clean Estimates
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]
harmonic_number, offset = measure_harmonic_offset(z_short, fs, fc, fp_clean; fft_length=2^25)
fp_refined = (fc + offset) / harmonic_number

zr_clean = resample(unrotate(z_short, offset, fs), fp_refined / fs)
start_clean = find_frame_start(zr_clean, xt, yt)
reference = coherent_average(zr_clean[start_clean:end], xt, yt, 50)

# Sweep Variables
snr_levels = [5, 0, -5, -7.5, -10, -12.5, -15, -20]
num_frames_to_avg_options = [10, 20, 50]

coherent_oracle = coherent_quality_sweep(z_short, reference, fs, fc, xt, yt, snr_levels, num_frames_to_avg_options; fp=fp_refined, start=start_clean, offset=offset, runs=3)
coherent_pipeline = coherent_quality_sweep(z_short, reference, fs, fc, xt, yt, snr_levels, num_frames_to_avg_options; runs = 3)
coherent_pipeline_autocorr_first = coherent_quality_sweep(z_short, reference, fs, fc, xt, yt, snr_levels, num_frames_to_avg_options; runs = 3, abs_first=false)

# Store results to avoid reruns
jldsave(joinpath(@__DIR__, "../..", "Results", "coherent_noise_sweep.jld2"); coherent_oracle, coherent_pipeline, coherent_pipeline_autocorr_first, snr_levels, num_frames_to_avg_options, fp_refined, start_clean)
