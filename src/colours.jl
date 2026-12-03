function iq_to_rgb(frame; contrast = quantile(abs.(vec(frame)), 0.99), brightness = 0.5)
    # Brightness will make everything brighter, making top end clipping more likely
    # Contrast will determine how much clipping we find acceptable (lower contrast will look duller)
    red = clamp.(brightness .+ real.(frame) ./ (2 * contrast), 0, 1)
    green = clamp.(brightness .+ imag.(frame) ./ (2 * contrast), 0, 1)

    return RGB.(red, green, 0)
end

function to_gray(img)
    # Scale brightness so 99th percentile becomes 1
    img = img ./ quantile(vec(img), 0.99)

    #Clamp so top 1% of pixels are white, and bottom 0% are black
    img = clamp.(img, 0, 1)

    # Convert to Gray image
    return Gray.(img)
end