-- █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
-- █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
-- Lakshmikanta Patra · https://github.com/frontendfixer/dots

-- Decoration and Animations Settings
local colors = require("lib.colors")


-- ============================================================
-- Decoration
-- ============================================================

hl.config({
  decoration = {
    rounding = 8,

    active_opacity = 1.0,
    inactive_opacity = 1.0,
    fullscreen_opacity = 1.0,

    dim_inactive = true,
    dim_strength = 0.1,
    dim_special = 0.98,

    shadow = {
      enabled = false,
    },

    -- Disable compositor blur for lower rendering overhead.
    blur = {
      enabled = false,
    },
  },
})


-- ============================================================
-- Animation Engine
-- ============================================================

hl.config({
  animations = {
    enabled = true,
  },
})


-- ============================================================
-- Curves
-- ============================================================

hl.curve("snappy", {
  type = "bezier",
  points = {
    { 0.16, 1.0 },
    { 0.3,  1.0 },
  },
})

hl.curve("linear", {
  type = "bezier",
  points = {
    { 0.0, 0.0 },
    { 1.0, 1.0 },
  },
})


-- ============================================================
-- Window Animations
-- ============================================================

-- 300 ms base window animation.
hl.animation({
  leaf = "windows",
  enabled = true,
  speed = 3,
  bezier = "snappy",
  style = "slide",
})

-- Faster movement / resize animation.
hl.animation({
  leaf = "windowsMove",
  enabled = true,
  speed = 2,
  bezier = "snappy",
})


-- ============================================================
-- Window Fade
-- ============================================================

-- Keep normal window fade short.
hl.animation({
  leaf = "fade",
  enabled = true,
  speed = 2,
  bezier = "linear",
})

-- Wayland context menus and other popups use this animation branch.
-- Disable it so right-click menus open/close immediately.
hl.animation({
  leaf = "fadePopups",
  enabled = false,
})


-- ============================================================
-- Workspace Animations
-- ============================================================

hl.animation({
  leaf = "workspaces",
  enabled = true,
  speed = 3,
  bezier = "snappy",
  style = "slide 15%",
})

hl.animation({
  leaf = "specialWorkspace",
  enabled = true,
  speed = 3,
  bezier = "snappy",
})


-- ============================================================
-- Borders
-- ============================================================

hl.animation({
  leaf = "border",
  enabled = true,
  speed = 1,
  bezier = "linear",
})


-- ============================================================
-- Continuous Border-Angle Animation
-- ============================================================

-- The previous "loop" animation continuously renders at display
-- refresh rate. It is unnecessary for a snappy desktop.
hl.animation({
  leaf = "borderangle",
  enabled = false,
})


-- ============================================================
-- Inheritance
-- ============================================================
-- Hyprland's animation tree lets unset children inherit from their
-- parent, so these are intentionally not duplicated:
--
--   windowsIn / windowsOut
--   fadeIn / fadeOut
--   workspacesIn / workspacesOut
