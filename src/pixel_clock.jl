using DSP, Statistics, Polynomials

function estimate_pixel_clock_frequency(z, fs, xt, yt; nframes = 4, nominal_rate = 60, abs_first = true)
    # Truncate to about nframes of samples
    N = nframes * round(Int, fs / nominal_rate)

    if abs_first
        # Compute Magnitude of the truncated signal
        z_truncated = abs.(z[1:N])

        # Subtract the mean to center the signal around zero
        z_truncated .-= mean(z_truncated)

        # Compute Auto-Correlation of the truncated signal
        R = xcorr(z_truncated)[N:end]
    else
        # Truncate the signal and subtract the mean to center the signal around zero
        z_truncated = z[1:N] .- mean(z[1:N])

        # Compute Auto-Correlation of the truncated signal
        R_complex = xcorr(z_truncated)

        # Take the magnitude afer correlating
        R = abs.(R_complex)[N:end]
    end
        

    # Search around 59-61 Hz window
    lo, hi = round(Int, fs / 61), round(Int, fs / 59)

    # Find the integer lag of the peak in samples
    peak_lag = lo + argmax(R[lo+1:hi+1]) - 1

    # Pick some neighbours of the peak
    y1, y2, y3 = R[peak_lag], R[peak_lag + 1], R[peak_lag + 2]

    # Fit a parabola to the peak and its neighbours
    p = fit(Polynomial, [-1, 0, 1], [y1, y2, y3])

    # Take where the derivative of the parabola is zero to find the fine peak location
    peak_fine = peak_lag + roots(derivative(p))[1]

    frame_rate = fs / peak_fine
    fp_estimated = frame_rate * xt * yt

    return frame_rate, fp_estimated, R
end