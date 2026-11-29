function iq_to_rgb(frame; contrast = quantile(abs.(vec(frame)), 0.99), brightness = 0.5)
    # Brightness will make everything brighter, making top end clipping more likely
    # Contrast will determine how much clipping we find acceptable (lower contrast will look duller)
    red = clamp.(brightness .+ real.(frame) ./ (2 * contrast), 0, 1)
    green = clamp.(brightness .+ imag.(frame) ./ (2 * contrast), 0, 1)

    return RGB.(red, green, 0)
end