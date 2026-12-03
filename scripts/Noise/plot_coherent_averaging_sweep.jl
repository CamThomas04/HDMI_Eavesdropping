using JLD2, Plots, Statistics
include(joinpath(@__DIR__, "plotting.jl"))

# NOTE: You must first run coherent_image_quality_sweep to generate the data
# Load the data from the file
data = load(joinpath(@__DIR__, "../..", "Results", "coherent_noise_sweep.jld2"))
oracle = data["coherent_oracle"]
pipeline = data["coherent_pipeline"]
snr_levels = data["snr_levels"]
num_frames_to_avg_options = data["num_frames_to_avg_options"]

p1 = generate_image_quality_vs_noise_plot(oracle, snr_levels, num_frames_to_avg_options; threshold=0.65, title="Image Quality vs Noise (clean clock and alignment)")
p2 = generate_image_quality_vs_noise_plot(pipeline, snr_levels, num_frames_to_avg_options; threshold=0.65, title="Image Quality vs Noise (full pipeline)", legend=false, ylabel="")

# margin to prevent axis labels getting clipped
p = plot(p1, p2; layout=(1,2), size=(1400,500), margin = 5*Plots.mm)

savefig(p, joinpath(@__DIR__, "../..", "Report_Figures", "coherent_noise_quality_sweep_fig14.png"))

display(p)