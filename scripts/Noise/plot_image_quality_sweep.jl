using JLD2

# NOTE: You must first run image_quality_sweep to generate the dat

# Load the data from the file
data = load(joinpath(@__DIR__, "../..", "Results", "noise_sweep.jld2"))
oracle = data["oracle"]
pipeline = data["pipeline"]
snr_levels = data["snr_levels"]

# Plot
function generate_image_quality_vs_noise_plot(data; title, legend=:bottomleft, ylabel="Correlation with Clean Reference")
    cols  = palette(:default)
    p = plot(xlabel="Added-Noise SNR (dB)", ylabel=ylabel, xflip=true, ylims=(0, 1), legend=legend, title=title, guidefontsize=12, tickfontsize=10, titlefontsize=13, legendfontsize=9)

    for (i, n) in enumerate(num_frames_to_avg_options)
        rows = filter(r -> r[2] == n, data)

        # Individual runs
        scatter!(p, [r[1] for r in rows], [r[4] for r in rows]; color=cols[i], alpha=0.35, markersize=3, markerstrokewidth=0, label="")

        # Median at each noise level
        meds = [median(r[4] for r in rows if r[1] == s) for s in snr_levels]
        plot!(p, snr_levels, meds; color=cols[i], lw=2, marker=:circle, label="$n frames")
    end

    # Demonstration of almost zero variability across noise variance
    for n in num_frames_to_avg_options, s in snr_levels
        q = [r[4] for r in data if r[2] == n && r[1] == s]
        println("$n frames, $s dB: spread = ", round(maximum(q) - minimum(q), digits=4))
    end

    # 0.65 was determine empirically from analyzing a bunch of runs
    hline!(p, [0.65]; color=:gray, linestyle=:dash, label="readability threshold (0.65)")
    return p 
end

p1 = generate_image_quality_vs_noise_plot(oracle; title="Image Quality vs Noise (clean clock and alignment)")
p2 = generate_image_quality_vs_noise_plot(pipeline; title="Image Quality vs Noise (full pipeline)", legend=false, ylabel="")

# margin to prevent axis labels getting clipped
p = plot(p1, p2; layout=(1,2), size=(1400,500), margin = 5*Plots.mm)

display(p)