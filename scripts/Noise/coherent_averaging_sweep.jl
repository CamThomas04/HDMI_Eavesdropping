include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, Polynomials, Random, JLD2
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 50 million samples for pixel clock estimation
z_short = z[1:60_000_000]  

# Clean Estimates
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]
harmonic_number, offset = measure_harmonic_offset(z_short, fs, fc, fp_clean; fft_length=2^25)
fp_refined = (fc + offset) / harmonic_number

zr_clean = resample(unrotate(z_short, offset, fs), fp_refined / fs)
start_clean = find_frame_start(zr_clean, xt, yt)
print("Start Clean: ", start_clean)
reference = coherent_average(zr_clean[start_clean:end], xt, yt, 50)

# Sweep Variables
snr_levels = [5, 0, -5, -7.5, -10, -15, -20]
num_frames_to_avg_options = [10, 20, 50]

results = []
for (j, snr) in enumerate(snr_levels)
    z_noisy = add_noise(z_short, snr; rng=MersenneTwister(1000j + 1))
    z_unrot = unrotate(z_noisy, offset, fs)
    z_resampled = resample(z_unrot, fp_refined / fs)
    z_aligned = z_resampled[start_clean:end]

    for n in num_frames_to_avg_options
        img = coherent_average(z_aligned, xt, yt, n)
        q = complex_quality(img, reference)
        push!(results, (snr, n, q))

        p = plot(iq_to_rgb(img); size=(1600, 1050), title="Coherent Averaging w/ $snr dB of noise, $n frames", xaxis="Quality = $(round(q, digits=3))")
        savefig(p, joinpath(@__DIR__, "../..", "Images/Coherent_Noise_Testing", "coherent_$(snr)_$n.png"))
    end
end

# Store results to avoid reruns
jldsave(joinpath(@__DIR__, "../..", "Results", "coherent_noise_sweep.jld2"); results, snr_levels, num_frames_to_avg_options, fp_refined, start_clean)