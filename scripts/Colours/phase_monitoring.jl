include(joinpath(@__DIR__, "../..", "src", "HDMIEavesdropping.jl"))
using .HDMIEavesdropping, DSP, WAV, FFTW, Plots, Statistics, Polynomials
include(joinpath(@__DIR__, "../", "config.jl"))

# Load the first data file
z = load_iq(RECORDING_1);

# Take the first 50 million samples for pixel clock estimation
z_short = z[1:50_000_000]  

# Estimate fp
fp_clean = estimate_pixel_clock_frequency(z_short, fs, xt, yt; nframes=20)[2]

# Calculate the offest
fft_length = 2^25
harmonic_number, offset = measure_harmonic_offset(z_short, fs, fc, fp_clean; fft_length = fft_length)

# Calculate a more precise pixel clock from the measured harmonic
fp_refined = (fc + offset) / harmonic_number

# Unrotate, resample, and align
z_unrot = unrotate(z_short, offset, fs)
z_resampled = resample(z_unrot, fp_refined / fs)
start = find_frame_start(z_resampled, xt, yt)
z_aligned = z_resampled[start:end]

# Stack frames as layers and average the complex values across them (coherent averaging)
num_frames = 20
frame_length = xt * yt

# Create 3D array of each frame
frames = reshape(z_aligned[1:frame_length * num_frames], xt, yt, num_frames)

first_frame = frames[:, :, 1]

phase_offsets = zeros(num_frames)

for i in 1:num_frames
    current_frame = frames[:, :, i]

    #=
    Multiply each pixel by the conjugate of the same pixel in frame 1. This gives, for every pixel, a complex 
    number whose angle is the phase difference between the two frames at that pixel.
    =#
    pixel_differences = current_frame .* conj.(first_frame)

    #=
    Add them all up. Pixels that agree on the phase difference reinforce each other, so the total points
     in the overall phase difference. =#
    total_difference = sum(pixel_differences)

    # The angle of that total is the frame's phase relative to frame 1.
    phase_offsets[i] = angle(total_difference)
end

p = plot(1:num_frames, phase_offsets; marker=:circle, legend=false, xlabel="Frame", ylabel="Phase Relative to Frame 1 (rad)")

savefig(p, "Report_Figures/long_phase_drift_fig10b.png")