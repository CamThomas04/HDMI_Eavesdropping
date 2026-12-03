include(joinpath(@__DIR__, "..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, FFTW, Plots, FileIO, ImageIO, Statistics
include(joinpath(@__DIR__, "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 15 million samples for pixel clock estimation
z_short = z[1:30_000_000]  

fp_estimated = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]
num_frames_to_avg = 10

# Manual: empirical clock + hand-tuned alignment shift
z_res_manual = resample(z_short, fp / fs)
img_manual = average_frames(z_res_manual, xt, yt, num_frames_to_avg; shift=(195, 215))

p1 = heatmap(to_gray(img_manual), color = :grays, yflip=true, axis=false, colorbar=false, size=(1600,900), aspectratio=1, title="Average Over $num_frames_to_avg Images Using Empircal Frame Rate Guess")

# Automated: autocorrelation clock + cross-correlation alignment
z_res_auto = resample(z_short, fp_estimated / fs)
start = find_frame_start(z_res_auto, xt, yt)
img_auto = average_frames(z_res_auto[start:end], xt, yt, num_frames_to_avg; shift=(0, 0))

p2 = heatmap(to_gray(img_auto), color = :grays, yflip=true, axis=false, colorbar=false, size=(1600,900), aspectratio=1, title="Average Over $num_frames_to_avg Images Using Automated Frame Rate Guess")

mkpath(joinpath(@__DIR__, "Images"))
save("Report_Figures/manual_pipeline_fig5a.png", to_gray(img_manual))
save("Report_Figures/automated_pipeline_fig5b.png", to_gray(img_auto))

# Numbers for the caption
println("empirical fp: ", round(fp, digits=0), " Hz")
println("estimated fp: ", round(fp_estimated, digits=0), " Hz")
println("difference:   ", round((fp_estimated - fp) / fp * 1e6, digits=2), " ppm")
println("frame start:  ", start)

display(p1)
display(p2)