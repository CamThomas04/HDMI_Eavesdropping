include(joinpath(@__DIR__, "..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, FFTW, Plots, FileIO, ImageIO
include(joinpath(@__DIR__, "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Interpolate and resample to the pixel clock frequency
z_resampled = resample(z, fp_nom / fs)

# First frame
z_1 = z_resampled[1:xt*yt]

# Convert the resampled data into an image
frame = permutedims(reshape(abs.(z_resampled[1:xt*yt]), xt, yt))

# Switch to raw matrix because heatmap was giving me grief with removing margins
img = (frame .- minimum(frame)) ./ (maximum(frame) - minimum(frame))
save("Report_Figures/resampled_amplitude_demodulated_image_fig1.png", Gray.(img))