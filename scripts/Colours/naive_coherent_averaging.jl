include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, Polynomials, ImageIO, FileIO
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 50 million samples for pixel clock estimation
z_short = z[1:50_000_000]  

# Estimate fp
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]

# Calculate the offset
fft_length = 2^25
harmonic_number, offset = measure_harmonic_offset(z_short, fs, fc, fp_clean; fft_length = fft_length)

# Calculate a more precise pixel clock from the measured harmonic
fp_refined = (fc + offset) / harmonic_number

# Unrotate, resample, and align
z_unrot = unrotate(z_short, offset, fs)
z_resampled = resample(z_unrot, fp_refined / fs)
start = find_frame_start(z_resampled, xt, yt)
z_aligned = z_resampled[start:end]

# Stack frames as layers and average the complex values across them (coherent averaging)
num_frames = 20
frame_length = xt * yt

# Create 3D array of each frame
frames = reshape(z_aligned[1:frame_length * num_frames], xt, yt, num_frames)

# Average each frame (Note: No abs. applied beacuase we need to keep phase)
coherent_image = permutedims(dropdims(mean(frames; dims = 3); dims = 3))

save("Report_Figures/long_coherent_averaging_fig10a.png", iq_to_rgb(coherent_image))

p = plot(iq_to_rgb(coherent_image); axis=false, size=(1600, 1050), title="Naive Coherent Averaging with FFT Length = 2^$(Int(log2(fft_length)))")
display(p)