function generate_image_quality_vs_noise_plot(data, snr_levels, num_frames_list; title, threshold, legend=:bottomleft, ylabel="Correlation with Clean Reference")
    cols  = palette(:default)
    p = plot(xlabel="Added-Noise SNR (dB)", ylabel=ylabel, xflip=true, ylims=(0, 1), legend=legend, title=title, guidefontsize=12, tickfontsize=10, titlefontsize=13, legendfontsize=9)

    for (i, n) in enumerate(num_frames_list)
        rows = filter(r -> r[2] == n, data)

        # Individual runs
        scatter!(p, [r[1] for r in rows], [r[4] for r in rows]; color=cols[i], alpha=0.35, markersize=3, markerstrokewidth=0, label="")

        # Median at each noise level
        meds = [median(r[4] for r in rows if r[1] == s) for s in snr_levels]
        plot!(p, snr_levels, meds; color=cols[i], lw=2, marker=:circle, label="$n frames")
    end

    # Turn on to demo small variance in oracle scenario
    #=
    # Demonstration of almost zero variability across noise variance
    for n in num_frames_to_avg_options, s in snr_levels
        q = [r[4] for r in data if r[2] == n && r[1] == s]
        println("$n frames, $s dB: spread = ", round(maximum(q) - minimum(q), digits=4))
    end
    =#

    # Determine thereshold empirically from analyzing a bunch of runs
    hline!(p, [threshold]; color=:gray, linestyle=:dash, label="readability threshold (0.65)")
    return p 
end