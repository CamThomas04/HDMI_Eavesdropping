include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, Polynomials, FileIO, ImageIO
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 30 million samples for pixel clock estimation
z_short = z[1:30_000_000]  

# Estimate fp
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]

_, offset = measure_harmonic_offset(z_short, fs, fc, fp_clean)
z_unrot = unrotate(z_short, offset, fs)

# Resample, align, and display a single frame
z_resampled = resample(z_unrot, fp_clean / fs)
frame_start = find_frame_start(z_resampled, xt, yt)
first_frame = permutedims(reshape(z_resampled[frame_start:xt*yt + frame_start - 1], xt, yt))

save("Report_Figures/single_unrotated_frame_fig8.png", iq_to_rgb(first_frame))

p = plot(iq_to_rgb(first_frame); axis=false, size=(1600, 1050), title="Single Unrotated Frame")
display(p)