include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, Statistics, FileIO, ImageIO, Colors, Printf, Random, Plots
include(joinpath(@__DIR__, "../config.jl"))

# Load 600 MHz recording
z6 = load_iq(joinpath("Recordings", "scene3-640x480-60-600M-64M-40M.dat"))[1:60_000_000]

function coherent_pipeline_prior(z, fc_new, fp_prior)
    k, offset = measure_harmonic_offset(z, fs, fc_new, fp_prior; fft_length=2^25)
    fp_ref = (fc_new + offset) / k
    zc = resample(unrotate(z, offset, fs), fp_ref / fs)
    s = find_frame_start(zc, xt, yt)
    return zc[s:end], k, offset, fp_ref
end

zt6, k6, off6, fp6 = coherent_pipeline_prior(z6, 600e6, 25_200_068.0)   # clock from 350 MHz
@printf("600 MHz with prior: k = %d, Delta = %.1f Hz, fp = %.0f Hz\n", k6, off6, fp6)
save(joinpath("Images/Other_Recordings", "600M_prior_coherent_1.png"), iq_to_rgb(coherent_average(zt6, xt, yt, 1)))
save(joinpath("Images/Other_Recordings", "600M_prior_coherent_5.png"), iq_to_rgb(coherent_average(zt6, xt, yt, 5)))
save(joinpath("Images/Other_Recordings", "600M_prior_coherent_10.png"), iq_to_rgb(coherent_average(zt6, xt, yt, 10)))
save(joinpath("Images/Other_Recordings", "600M_prior_coherent_20.png"), iq_to_rgb(coherent_average(zt6, xt, yt, 20)))