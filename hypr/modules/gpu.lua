-- GPU-specific configuration (automatically configured by install.sh)
-- Supported profiles: "auto" | "nvidia" | "hybrid-nvidia" | "amd" | "intel"

local gpu_profile = "auto"

local function detect_nvidia_runtime()
    if type(io) ~= "table" or type(io.open) ~= "function" then
        return false
    end
    local f = io.open("/sys/module/nvidia_drm/parameters/modeset", "r")
    if f then
        f:close()
        return true
    end
    return false
end

local effective_profile = gpu_profile
if effective_profile == "auto" then
    effective_profile = detect_nvidia_runtime() and "nvidia" or "generic"
end

if effective_profile == "nvidia" then
    -- Dedicated NVIDIA GPU — best Wayland performance & compatibility
    -- Requires: nvidia_drm.modeset=1, egl-wayland, libva-nvidia-driver
    hl.env("LIBVA_DRIVER_NAME", "nvidia")
    hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
    hl.env("NVD_BACKEND", "direct")
    -- Optional (uncomment only if specific GBM apps misbehave on pure NVIDIA):
    -- hl.env("GBM_BACKEND", "nvidia-drm")

    hl.config({
        opengl = {
            nvidia_anti_flicker = true,
        },
        cursor = {
            -- 2 = auto: uses hardware cursors safely and avoids NVIDIA cursor glitches
            no_hardware_cursors = 2,
        },
    })
elseif effective_profile == "hybrid-nvidia" then
    -- Hybrid GPU (Intel/AMD iGPU + NVIDIA dGPU)
    -- Keeps PRIME offload intact without forcing NVIDIA globally on every app.
    hl.env("NVD_BACKEND", "direct")
    -- Optional: pin primary compositor card if needed (check /dev/dri/by-path):
    -- hl.env("AQ_DRM_DEVICES", "/dev/dri/card1:/dev/dri/card0")

    hl.config({
        opengl = {
            nvidia_anti_flicker = true,
        },
        cursor = {
            no_hardware_cursors = 2,
        },
    })
elseif effective_profile == "amd" then
    hl.env("LIBVA_DRIVER_NAME", "radeonsi")
elseif effective_profile == "intel" then
    hl.env("LIBVA_DRIVER_NAME", "iHD")
end
