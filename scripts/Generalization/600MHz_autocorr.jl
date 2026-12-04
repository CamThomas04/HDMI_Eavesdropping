include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, Statistics, FileIO, ImageIO, Colors, Printf, Random, Plots
include(joinpath(@__DIR__, "../config.jl"))

# Load 600 MHz recording
z6 = load_iq(joinpath("Recordings", "scene3-640x480-60-600M-64M-40M.dat"))[1:60_000_000]
_, _, R6 = estimate_pixel_clock_frequency(z6, fs, xt, yt; nframes=20, abs_first=false)

lo = round(Int, fs/61)
hi = round(Int, fs/59)
lags = lo:hi

p = plot(lags ./ fs .* 1e3, R6[lags .+ 1]; xlabel="lag (ms)", ylabel="|R|", label="600 MHz")

# Vertical line of fp from the 350 MHz experiment
vline!(p, [1e3 * xt * yt / 25_200_068]; label="true frame period", linestyle=:dash)

savefig(p, "Report_Figures/600_autocorr.png")

display(p)