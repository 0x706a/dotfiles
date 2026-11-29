-- Catppuccin Latte — Hyprland palette (loaded by hyprland.lua via dofile)
return {
    accent     = "rgba(ac4001ee)",  -- the ONE accent ink: active border, waybar №, cursor
    accent_dim = "rgba(7c2e01ee)",  -- same ink, darker: far end of the border gradient
    active1  = "rgba(ac4001ee)",  -- peach, darkened as waybar.css's
    active2  = "rgba(df8e1dee)",  -- yellow
    angle    = 45,
    inactive = "rgba(bcc0ccaa)",  -- surface1
    shadow   = "rgba(4c4f6959)",  -- dark grey drop-shadow (latte @text) — was a pale white halo.
                                   -- Darkness is what makes it read as a shadow; tune alpha 0x4d..0x66 if heavy/faint.
}
