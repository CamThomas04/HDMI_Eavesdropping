function measure_harmonic_offset(z, fs, fc, fp; fft_length = 2^20, search_width = 10e3)
    # -- Step 1: Create a hi-res spectrum of the recording
    freqs = fftshift(fftfreq(fft_length, fs))
    power_spectrum = fftshift(abs2.(fft(z[1:fft_length] .* hanning(fft_length))))

    # -- Step 2: Predict the location of the harmonic
    # This is the harmonic that is closest to the current centre frequency
    harmonic_number = round(Int, fc / fp)
    # This is how much we'd need to shift by to get this harmonic at baseband
    predicted_offset = harmonic_number * fp - fc

    # -- Step 3: Find peak frequency bin within the search width
    search_indices = findall(abs.(freqs .- predicted_offset) .< search_width)
    peak_index = search_indices[argmax(power_spectrum[search_indices])]

    # -- Step 4: Parabolic interpolation to find the fraction of a bin where the peak would be
    # Log power at the peak bin and it's neighbours
    y_left = log(power_spectrum[peak_index - 1])
    y_peak = log(power_spectrum[peak_index])
    y_right = log(power_spectrum[peak_index + 1])

    # Fit a parabola and find where it's slop is zero
    p = fit(Polynomial, [-1, 0, 1], [y_left, y_peak, y_right])
    fraction_of_bin = roots(derivative(p))[1]

    bin_width = fs / fft_length
    measured_offset = freqs[peak_index] + fraction_of_bin * bin_width

    return harmonic_number, measured_offset
end

function unrotate(z, offset, fs)
    sample_ind = 0:length(z) - 1

    # Unrotate to move the harmonic to 0Hz
    unrotation_phasor = cis.(2 * pi * -offset .* sample_ind ./ fs)
    z_unrot = z .* unrotation_phasor

    return z_unrot
end