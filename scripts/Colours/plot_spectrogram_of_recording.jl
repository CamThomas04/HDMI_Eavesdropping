include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 30 million samples for pixel clock estimation
z_short = z[1:30_000_000]  

# Estimate fp
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]

# Create spectrogram with 50% overlap
S = spectrogram(z_short[1:2^22], 4096, 2048; fs=fs, window=hanning)

# Shift frequencies and the power matrix
f = fftshift(freq(S)) ./ 1e6
P = fftshift(power(S), 1)

# Scale so the strongest bin becomes 1
P ./= maximum(P)

# Plot a logarithmic spectrogram
p = heatmap(time(S) .* 1e3, f, pow2db.(P); clims=(-60, 0), xlabel="Time (ms)", ylabel="MHz from fc", colorbar_title="dB", legend=false)

# Find harmonics in the baseband window
ks = ceil(Int, (fc - fs/2) / fp_clean) : floor(Int, (fc + fs/2) / fp_clean)

# Baseband positions in MHz
hs = (ks .* fp_clean .- fc) ./ 1e6


# Horizontal dotted lines at harmonics of the pixel clock
hline!(hs; color=:white, linestyle=:dash, alpha=0.6, label="")
for (k, h) in zip(ks, hs)
    annotate!(1, h + 1.5, text("k = $k", 9, :white, :left))
end


savefig(p, "Report_Figures/spectrogram_fig7.png")

display(p)