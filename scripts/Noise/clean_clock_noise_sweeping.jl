include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, Random
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 30 million samples for pixel clock estimation
z_short = z[1:60_000_000]  

# Show image quality against SNR using clean clock and alignment
snr_levels = [5, 0, -5, -7.5, -10, -15]
num_frames_to_avg_options = [10, 20, 50]

# Generate Clean Reference Image
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes = 20)[2]
zr_clean = resample(z_short, fp_clean / fs)
start_clean = find_frame_start(zr_clean, xt, yt; n=10)
z_trunc_clean = zr_clean[start_clean:end]
ref = average_frames(z_trunc_clean, xt, yt, 50; shift=(0,0))

results = []
for (j, snr_level) in enumerate(snr_levels)
    for run in 1:3
        # Fixed seed to allow for reproducability
        rng = MersenneTwister(10j + run)

        z_noisy = add_noise(z_short, snr_level; rng=rng)
        zr = resample(z_noisy, fp_clean / fs)
        z_trunc = zr[start_clean:end]
        for num_frames_to_avg in num_frames_to_avg_options     
            averaged = average_frames(z_trunc, xt, yt, num_frames_to_avg; shift=(0,0))
            quality = image_quality(averaged, ref)
            push!(results, (snr_level, num_frames_to_avg, run, quality))
            # Uncomment to save figures
            #hm = heatmap(averaged, color = :grays, yflip=true, size=(1600,900), aspectratio=1, xlabel="Image Quality: $(round(quality, digits=3))", title="$snr_level (dB), $num_frames_to_avg Frames Averages")
            #savefig(hm, "Images/Noise_Testing/$snr_level-$num_frames_to_avg.png")
        end
    end
end

# Plot
cols  = palette(:default)

p = plot(xlabel="Added-Noise SNR (dB)", ylabel="Correlation with Clean Reference", xflip=true, ylims=(0, 1), legend=:bottomleft, title="Image Quality vs Noise (clean clock and alignment)")

for (i, n) in enumerate(num_frames_to_avg_options)
    rows = filter(r -> r[2] == n, results)

    # Individual runs
    scatter!(p, [r[1] for r in rows], [r[4] for r in rows]; color=cols[i], alpha=0.35, markersize=3, markerstrokewidth=0, label="")

    # Median at each noise level
    meds = [median(r[4] for r in rows if r[1] == s) for s in snr_levels]
    plot!(p, snr_levels, meds; color=cols[i], lw=2, marker=:circle, label="$n frames")
end

# 0.65 was determine empirically from analyzing a bunch of runs
hline!(p, [0.65]; color=:gray, linestyle=:dash, label="readability threshold (0.65)")
display(p)

# Demonstration of almost zero variability across noise variance
for n in num_frames_to_avg_options, s in snr_levels
    q = [r[4] for r in results if r[2] == n && r[1] == s]
    println("$n frames, $s dB: spread = ", round(maximum(q) - minimum(q), digits=4))
end