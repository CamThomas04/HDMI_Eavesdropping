using Random, Statistics

function add_noise(z, snr_db; rng=Random.default_rng())
    #Average Signal Power
    power = mean(abs2, z)

    # Noise standard deviation
    std_dev = sqrt(power / 10^(snr_db / 10))

    # Return the signal with random Gaussian noise scaled by the snr
    return z .+ std_dev .* randn(rng, eltype(z), size(z))
end

function image_quality(img, ref)
    # 1 would mean identical here, 0 would mean unrelated
    return cor(vec(img), vec(ref))
end

# Complex version of the above function
function complex_quality(img, ref)
    a = vec(img) .- mean(img)
    b = vec(ref) .- mean(ref)
    return abs(sum(conj.(a) .* b)) / sqrt(sum(abs2, a) * sum(abs2, b))
end

function quality_sweep(z_raw, ref, fs, xt, yt, snr_levels, num_frames_to_average_list; fp=nothing, start=nothing, runs=1, save_dir=nothing)
    results = []

    for (j, snr) in enumerate(snr_levels), run in 1:runs
        # Add reproducible noise, and reconstruct the images with varying averaging lengths
        z_noisy = add_noise(z_raw, snr; rng=MersenneTwister(1000j + run))
        imgs = reconstruct(z_noisy, fs, xt, yt, num_frames_to_average_list; fp=fp, start=start)

        # Add the image quality, and optionally save the images
        for (n, img) in zip(num_frames_to_average_list, imgs)
            q = image_quality(img, ref)
            push!(results, (snr, n, run, q))

            if !isnothing(save_dir)
                mkpath(save_dir)
                hm = heatmap(img; color=:grays, yflip=true, size=(1600, 900), aspect_ratio=1, xlabel="Image quality: $(round(q, digits=3))", title="$snr dB, $n frames averaged")
                savefig(hm, joinpath(save_dir, "$(snr)dB_$(n)frames_run$(run).png"))
            end
        end
    end
    return results
end

function coherent_quality_sweep(z_raw, ref, fs, fc, xt, yt, snr_levels, num_frames_to_average_list; fp=nothing, offset=nothing, start=nothing, runs=1, save_dir=nothing)
    results = []

    for (j, snr) in enumerate(snr_levels), run in 1:runs
        # Add reproducible noise, and coherently reconstruct the images with varying averaging lengths
        z_noisy = add_noise(z_raw, snr; rng=MersenneTwister(1000j + run))
        imgs = reconstruct_coherent(z_noisy, fs, fc, xt, yt, num_frames_to_average_list; fp=fp, offset=offset, start=start)

        # Add the image quality, and optionally save the images
        for (n, img) in zip(num_frames_to_average_list, imgs)
            q = complex_quality(img, ref)
            push!(results, (snr, n, run, q))

            if !isnothing(save_dir)
                mkpath(save_dir)
                p = plot(iq_to_rgb(img); size=(1600, 900), aspect_ratio=1, xlabel="Image quality: $(round(q, digits=3))", title="$snr dB, $n frames coherently averaged")
                savefig(p, joinpath(save_dir, "coherent_$(snr)dB_$(n)frames_run$(run).png"))
            end
        end
    end
    return results
end

function ppm_error(f, f_ref)
    return abs(f - f_ref) / f_ref * 1e6
end

function clock_error_sweep(z_raw, fs, xt, yt, snr_levels, nframes_options; num_runs=5, abs_first=true)
    results = []

    for nfo in nframes_options
        for (j, snr_level) in enumerate(snr_levels)
            runs = []
            for i in 1:num_runs
                # Add reproducible noise (same seed for each SNR/run pair, so both variants see identical noise)
                z_noisy = add_noise(z_raw, snr_level; rng=MersenneTwister(1000j + i))
                # Estimate fp
                fp_estimated = estimate_pixel_clock_frequency(z_noisy, fs, xt, yt; nframes=nfo, abs_first=abs_first)[2]
                push!(runs, fp_estimated)
            end
            # Store
            push!(results, (nfo, snr_level, runs))
        end
    end

    return results
end