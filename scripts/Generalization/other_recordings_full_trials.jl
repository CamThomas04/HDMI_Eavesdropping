include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, Statistics, FileIO, ImageIO, Colors, Printf, Random, Plots
include(joinpath(@__DIR__, "../config.jl"))

# Full Coherent Pipeline
function coherent_pipeline(z, fc_new)
    fp_est = estimate_pixel_clock_frequency(z, fs, xt, yt; nframes=20, abs_first=false)[2]
    k, offset = measure_harmonic_offset(z, fs, fc_new, fp_est; fft_length=2^25)
    fp_ref = (fc_new + offset) / k
    zc = resample(unrotate(z, offset, fs), fp_ref / fs)
    s = find_frame_start(zc, xt, yt)
    return zc[s:end], k, offset, fp_ref
end

#Baseline as well as a recording centred at 600 MHz and 700 MHz to test the robustness of the pipeline
recordings = [
    (basename(RECORDING_1), fc),
    ("scene3-640x480-60-600M-64M-40M.dat", 600e6),
    ("scene3-640x480-60-700M-64M-40M.dat", 700e6),
]

for (file, fc_new) in recordings
    z = load_iq(joinpath("Recordings", file))[1:60_000_000]
    name = splitext(file)[1]

    # Clean Image with single frame and 5 frames
    zt, k, offset, fp_ref = coherent_pipeline(z, fc_new)
    save(joinpath("Images/Other_Recordings", "$(name)_coherent_1.png"), iq_to_rgb(coherent_average(zt, xt, yt, 1)))
    save(joinpath("Images/Other_Recordings", "$(name)_coherent_5.png"), iq_to_rgb(coherent_average(zt, xt, yt, 5)))
    @printf("%s clean:  k = %d, Delta = %.1f Hz, fp = %.0f Hz\n", file, k, offset, fp_ref)

    # Noisy Images with -10 dB and a full pipieline experiment
    zn = add_noise(z, -10; rng=MersenneTwister(1))
    ztn, kn, offn, fpn = coherent_pipeline(zn, fc_new)
    save(joinpath("Images/Other_Recordings", "$(name)_coherent_20_m10dB.png"), iq_to_rgb(coherent_average(ztn, xt, yt, 20)))
    @printf("%s -10dB:  k = %d, Delta = %.1f Hz, fp = %.0f Hz\n", file, kn, offn, fpn)
end