include(joinpath(@__DIR__, "..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, Plots
include(joinpath(@__DIR__, "config.jl"))

z = load_iq(RECORDING_1);

# Estimate the pixel clock frequency using the first 4 frames
_, _, R = estimate_pixel_clock_frequency(z, fs, xt, yt; nframes=4)

# Plot only the 59–61 Hz search window
lo, hi = round(Int, fs / 61), round(Int, fs / 59)
lags = lo:hi
p = plot(lags ./ fs .* 1e3, R[lags .+ 1]; xlabel="lag (ms)", ylabel="R", label="Auto-Correlation", color=:blue)

savefig(p, "Report_Figures/auto_correlation_fig3.png")

display(p)