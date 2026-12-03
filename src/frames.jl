using FFTW, Statistics

function find_frame_start(z, xt, yt; n=10, H=(640, 16, 96, 48), V=(480, 10, 2, 33))

    # Circular Cross-Correlation Helper Function
    function circ_xcorr(a, b)
        real(ifft(fft(a .- mean(a)) .* conj(fft(b .- mean(b)))))
    end

    # Offset Finder Helper Function
    function best_offset(profile, template)
        # Compute the circular cross-correlation
        corr = circ_xcorr(profile, template)

        # Find the index of the maximum correlation
        max_index = argmax(abs.(corr)) - 1

        return max_index
    end

    # -- Pass 1: Find the Line Start
    h = zeros(xt)
    # Fill with a mask for the sync interval (H[3])
    h[H[1]+1 : H[1]+H[2]] .= 1.0 # front porch
    h[H[1]+H[2]+H[3]+1 : end] .= 1.0 # back porch
    # Average the first n frames
    avg = average_frames(z, xt, yt, n; shift=(0, 0))
    # Calculate the profile and find the best offset
    column_shift = best_offset(vec(mean(avg, dims=1)), h)

    # -- Pass 2: Find the First Active Line
    v = zeros(yt)
    # Fill with a mask for the full vertical blanking interval
    v[V[1]+1:end] .= 1.0
    # Average the first n frames with the column shift applied
    avg = average_frames(z[column_shift+1:end], xt, yt, n; shift=(0, 0))
    row_shift = best_offset(vec(mean(avg, dims=2)), v) 

    # -- Return the index of the active pixel
    return row_shift * xt + column_shift + 1
end

function average_frames(z, xt, yt, n; shift=(0, 0))
    total = zeros(yt, xt)

    for i in 1:n
        # Extract the i-th frame from the resampled data
        z_i = z[(i-1)*xt*yt+1 : i*xt*yt]
        # Shape the data
        image_i = permutedims(reshape(abs.(z_i), xt, yt))
        # Add to running total
        total .+= circshift(image_i, shift)
    end

    return total ./ n
end

function coherent_average(z, xt, yt, num_frames)
    frame_length = xt * yt

    # Create 3D array of each frame
    frames = reshape(z[1:frame_length * num_frames], xt, yt, num_frames)

    # Average each frame (Note: No abs. applied beacuase we need to keep phase)
    coherent_average = permutedims(dropdims(mean(frames; dims = 3); dims = 3))
end

function reconstruct(z_raw, fs, xt, yt, num_frames_to_average_list; fp=nothing, start=nothing)
    # Estimate Pixel Clock if it wasn't passed
    fp = isnothing(fp) ? estimate_pixel_clock_frequency(z_raw, fs, xt, yt; nframes=20)[2] : fp
    # Resample
    zr = resample(z_raw, fp / fs)
    # Truncate for alignment, if it wasn't passed
    start = isnothing(start) ? find_frame_start(zr, xt, yt) : start
    zt = zr[start:end]

    # Return a matrix for every entry in the passed list
    return [average_frames(zt, xt, yt, n; shift=(0, 0)) for n in num_frames_to_average_list]
end

# Coherent Version of Above Function
function reconstruct_coherent(z, fs, fc, xt, yt, num_frames_to_average_list; fp=nothing, start=nothing, offset=nothing, abs_first = true)
    # Estimate Pixel Clock if it wasn't passed
    fp = isnothing(fp) ? estimate_pixel_clock_frequency(z, fs, xt, yt; nframes=20, abs_first = abs_first)[2] : fp

    # Harmonic offset (supplied, or measured)
    if isnothing(offset)
        harmonic_number, offset = measure_harmonic_offset(z, fs, fc, fp; fft_length=2^25)
        # Refines the pixel clock
        fp = (fc + offset) / harmonic_number
    end

    # Resample
    z_resampled = resample(unrotate(z, offset, fs), fp / fs)

    # Truncate for alignment, if it wasn't passed
    start = isnothing(start) ? find_frame_start(z_resampled, xt, yt) : start
    zt = z_resampled[start:end]

    return [coherent_average(zt, xt, yt, n) for n in num_frames_to_average_list]
end