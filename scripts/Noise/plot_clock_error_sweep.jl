include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, JLD2, Plots, Statistics
include(joinpath(@__DIR__, "plotting.jl"))

# NOTE: You must first run the clock error sweep to generate the data
data = load(joinpath(@__DIR__, "../..", "Results", "clock_error_sweep.jld2"))
fp_ref = data["fp_ref"]
snr_levels = data["snr_levels"]
nframes_options = data["nframes_options"]
res_abs_first = data["res_abs_first"]
res_abs_after = data["res_abs_after"]

p1 = generate_clock_error_sweep_plot(res_abs_first, fp_ref, snr_levels, nframes_options; title="abs first then autocorrelation")
p2 = generate_clock_error_sweep_plot(res_abs_after, fp_ref, snr_levels, nframes_options; title="Autocorrelation first then abs", legend=false, ylabel="")

p = plot(p1, p2; layout=(1,2), size=(1400,500), margin=5*Plots.mm)

savefig(p, joinpath(@__DIR__, "../..", "Report_Figures", "clock_error_sweep_fig15.png"))

display(p)