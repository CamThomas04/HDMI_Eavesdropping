include(joinpath(@__DIR__, "..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics
include(joinpath(@__DIR__, "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 30 million samples for pixel clock estimation
z_short = z[1:30_000_000]  

#First sweep the nframes paramter showing clock estimation error against SNR
nframes_options = [5,10,20]
snr_levels = [10, 5, 0, -5, -10, -15]

results = []

for nfo in nframes_options
    for snr_level in snr_levels
        runs = []
        for i in 1:5
            # Add Noise
            local z_noisy = add_noise(z_short, snr_level)
            # Estimate fp
            local fp_estimated = estimate_pixel_clock_frequency(z_noisy, fs, xt, yt; nframes=nfo)[2]
            push!(runs, fp_estimated)
        end
        # Store
        push!(results, (nfo, snr_level, runs))
    end
end

# Reference: The clean estimate using the most data
fp_ref = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes = maximum(nframes_options))[2]

function ppm_error(f, fp_ref)
    # clip to avoid log(0)
    return max(abs(f - fp_ref) / fp_ref * 1e6, 1e-3)
end

p = plot(xlabel="Added Noise SNR (dB)", ylabel="Clock Error vs. Clean Estimate (ppm)", yscale=:log10, title="Pixel-Clock Estimation Error vs. Noise")

for nfo in nframes_options
    rows = filter(r -> r[1] == nfo, results)
    snrs = [r[2] for r in rows]
    errs = [ppm_error.(r[3], fp_ref) for r in rows]

    med = median.(errs)
    lo  = med .- minimum.(errs)
    hi  = maximum.(errs) .- med
    plot!(p, snrs, med; yerror=(lo, hi), marker=:circle, label="nframes = $nfo")
end

# How accurate the clock must be for an n-frame average
for n in (10, 25, 50)
    hline!(p, [1 / (0.42n)]; linestyle=:dash, color=:gray, label="tolerance for $n-frame avg")
end

display(p)

# Second show image quality against SNR using clean clock and alignment

# Third the same plot with the full pipeline (showing what a real attacker could achieve)