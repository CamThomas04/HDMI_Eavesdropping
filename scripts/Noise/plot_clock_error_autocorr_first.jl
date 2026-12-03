using JLD2, Plots, Statistics
include(joinpath(@__DIR__, "plotting.jl"))

# NOTE: You must first run coherent_image_quality_sweep to generate the data
# Load the data from the file
data = load(joinpath(@__DIR__, "../..", "Results", "coherent_noise_sweep.jld2"))
coherent_pipeline_autocorr_first = data["coherent_pipeline_autocorr_first"]
snr_levels = data["snr_levels"]
num_frames_to_avg_options = data["num_frames_to_avg_options"]

p = generate_image_quality_vs_noise_plot(coherent_pipeline_autocorr_first, snr_levels, num_frames_to_avg_options; threshold=0.65, title="Image Quality vs Noise (autocorrelation first)")

savefig(p, joinpath(@__DIR__, "../..", "Report_Figures", "coherent_noise_quality_sweep_autocorr_first_fig16.png"))

plot(p)