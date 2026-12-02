include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, JLD2
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 60 million samples for pixel clock estimation
z_short = z[1:60_000_000]  

# Compute the best estimate we have
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]
k, offset = measure_harmonic_offset(z_short, fs, fc, fp_clean; fft_length=2^25)
fp_ref = (fc + offset) / k

#First sweep the nframes paramter showing clock estimation error against SNR
nframes_options = [5,10,20]
snr_levels = [10, 5, 0, -5, -10, -15]

res_abs_first = clock_error_sweep(z_short, fs, xt, yt, snr_levels, nframes_options; abs_first=true)
res_abs_after = clock_error_sweep(z_short, fs, xt, yt, snr_levels, nframes_options; abs_first=false)

jldsave(joinpath(@__DIR__, "../..", "Results", "clock_error_sweep.jld2"); res_abs_first, res_abs_after, snr_levels, nframes_options, fp_ref)