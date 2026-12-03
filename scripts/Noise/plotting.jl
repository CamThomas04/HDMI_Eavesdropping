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
    hline!(p, [threshold]; color=:gray, linestyle=:dash, label="readability threshold ($threshold)")
    return p 
end

function generate_clock_error_sweep_plot(data, fp_ref, snr_levels, num_frames_list; title, legend = :topleft, ylabel="Clock Error vs Harmonic-Refined Clock (ppm)")
    # Anything above counts as a failure
    cap  = 10.0
    cols = palette(:default)

    # Small sideways offsets (dB) to avoid overlap
    dodge = Dict(5 => -0.6, 10 => 0.0, 20 => 0.6)

    p = plot(xlabel="Added-Noise SNR (dB)", ylabel=ylabel, yscale=:log10, ylims=(1e-3, 1.5cap), xflip=true, legend=legend, title=title)

    for (i, nfo) in enumerate(num_frames_list)
        rows = filter(r -> r[1] == nfo, data)
        snrs = [r[2] for r in rows] .+ dodge[nfo]

        # Clip
        errs = [max.(ppm_error.(r[3], fp_ref), 1e-3) for r in rows]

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

    return p
end