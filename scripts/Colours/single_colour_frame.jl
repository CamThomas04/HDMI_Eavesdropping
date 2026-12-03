include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, FileIO
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 30 million samples for pixel clock estimation
z_short = z[1:30_000_000]  

# Estimate fp
fp_estimated = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]

# Resample
z_resampled = resample(z_short, fp_estimated / fs)

# Find the frame start
start = find_frame_start(z_resampled, xt, yt; n=10)

# Truncate to the first live pixel
z_truncated = z_resampled[start:end]

# Do NOT take magnitude, because we care about phase
frame = permutedims(reshape(z_truncated[1:xt*yt], xt, yt))

image = iq_to_rgb(frame)

save("Report_Figures/phase_preserving_display_fig6.png", image)

plot(image)