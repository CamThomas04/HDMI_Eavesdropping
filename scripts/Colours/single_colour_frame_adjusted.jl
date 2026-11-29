include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, Polynomials
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 30 million samples for pixel clock estimation
z_short = z[1:30_000_000]  

# Estimate fp
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]

# -- Step 1: Create a hi-res spectrum of the recording
fft_length = 2^20
freqs = fftshift(fftfreq(fft_length, fs))
power_spectrum = fftshift(abs2.(fft(z_short[1:fft_length] .* hanning(fft_length))))

# -- Step 2: Predict the location of the harmonic
# This is the harmonic that is closest to the current centre frequency
harmonic_number = round(Int, fc / fp_clean)
# This is how much we'd need to shift by to get this harmonic at baseband
predicted_offset = harmonic_number * fp_clean - fc

# -- Step 3: Find peak frequency bin within 10kHz of the prediction
search_width = 10e3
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

# -- Step 5: Unroate to move the harmonic to 0Hz
sample_ind = 0:length(z_short) - 1
unrotation_phasor = cis.(2 * pi * -measured_offset .* sample_ind ./ fs)
z_unrot = z_short .* unrotation_phasor

# -- Step 6: Resample, align, and display a single frame
z_resampled = resample(z_unrot, fp_clean / fs)
frame_start = find_frame_start(z_resampled, xt, yt)
first_frame = permutedims(reshape(z_resampled[frame_start:xt*yt + frame_start - 1], xt, yt))

plot(iq_to_rgb(first_frame), axis=false)