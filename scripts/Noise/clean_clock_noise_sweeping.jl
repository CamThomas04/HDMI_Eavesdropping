include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 30 million samples for pixel clock estimation
z_short = z[1:60_000_000]  

# Show image quality against SNR using clean clock and alignment
snr_levels = [5, 0, -5, -10, -15, -20]
num_frames_to_avg_options = [10, 20, 50]

# Generate Clean Reference Image
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes = 20)[2]
zr_clean = resample(z_short, fp_clean / fs)
start_clean = find_frame_start(zr_clean, xt, yt; n=10)
z_trunc_clean = zr_clean[start_clean:end]
ref = average_frames(z_trunc_clean, xt, yt, 50; shift=(0,0))

results = []
for snr_level in snr_levels
    z_noisy = add_noise(z_short, snr_level)
    zr = resample(z_noisy, fp_clean / fs)
    z_trunc = zr[start_clean:end]
    for num_frames_to_avg in num_frames_to_avg_options
        averaged = average_frames(z_trunc, xt, yt, num_frames_to_avg; shift=(0,0))
        quality = image_quality(averaged, ref)
        hm = heatmap(averaged, color = :grays, yflip=true, size=(1600,900), aspectratio=1, xlabel="Image Quality: $(round(quality, digits=3))", title="$snr_level (dB), $num_frames_to_avg Frames Averages")
        savefig(hm, "Images/Noise_Testing/$snr_level-$num_frames_to_avg.png")

        push!(results, (snr_level, num_frames_to_avg, quality))
    end
end