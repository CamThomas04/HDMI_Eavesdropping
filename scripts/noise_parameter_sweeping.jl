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

# Anything above counts as a failure
cap  = 10.0
cols = palette(:default)

# Small sideways offsets (dB) to avoid overlap
dodge = Dict(5 => -0.6, 10 => 0.0, 20 => 0.6)

p = plot(xlabel="Added-Noise SNR (dB)", ylabel="Clock Error vs Clean Estimate (ppm)", yscale=:log10, ylims=(1e-3, 1.5cap), xflip=true, legend=:topleft, title="Pixel-Clock Estimation Error vs. Noise")

for (i, nfo) in enumerate(nframes_options)
    rows = filter(r -> r[1] == nfo, results)
    snrs = [r[2] for r in rows] .+ dodge[nfo]
    errs = [ppm_error.(r[3], fp_ref) for r in rows]

    # Individual runs
    xs = reduce(vcat, [fill(s, length(e)) for (s, e) in zip(snrs, errs)])
    ys = reduce(vcat, errs)
    ok = ys .<= cap

    # Plot points and stick triangles to the top of the plot
    scatter!(p, xs[ok], ys[ok]; color=cols[i], alpha=0.35, markersize=3, markerstrokewidth=0, label="")
    scatter!(p, xs[.!ok], fill(cap, count(.!ok)); color=cols[i], marker=:utriangle, markersize=6, label="")

    # Median line
    plot!(p, snrs, min.(median.(errs), cap); color=cols[i], lw=2, marker=:circle, label="nframes = $nfo")
end

# Legend entries explaining the markers
scatter!(p, [NaN], [NaN]; color=:gray, alpha=0.35, markerstrokewidth=0, label="Individual Runs")
scatter!(p, [NaN], [NaN]; color=:gray, marker=:utriangle, label="Failed (> $(Int(cap)) ppm)")

# Tolerance lines, labelled directly
for (n, ls) in zip((10, 25, 50), (:dash, :dot, :dashdot))
    tol = 1 / (0.42n)
    hline!(p, [tol]; color=:gray, linestyle=ls, label="")
    annotate!(p, maximum(snr_levels), tol, text(" $n-frame tolerance", 8, :gray, :left, :bottom))
end

display(p)

# Second show image quality against SNR using clean clock and alignment

# Third the same plot with the full pipeline (showing what a real attacker could achieve)