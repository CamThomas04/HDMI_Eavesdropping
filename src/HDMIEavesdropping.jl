module HDMIEavesdropping

using DSP, FFTW, Statistics, Plots, Colors, ImageIO, FileIO

include("file_loader.jl")
include("pixel_clock.jl")
include("frames.jl")
include("noise.jl")
include("colours.jl")
include("unrotation.jl")

export load_iq, estimate_pixel_clock_frequency, average_frames, find_frame_start, add_noise, image_quality, quality_sweep, reconstruct, iq_to_rgb, measure_harmonic_offset, unrotate, coherent_average, complex_quality, coherent_quality_sweep, ppm_error, clock_error_sweep, to_gray

end