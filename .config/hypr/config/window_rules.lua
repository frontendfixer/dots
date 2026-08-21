-- Window and layer rules

local function wr(rule)
  hl.window_rule(rule)
end

-- Position / center
wr({ match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol|com.saivert.pwvucontrol)$" }, center = true })
wr({ match = { class = "^([Ff]erdium)$" }, center = true })
wr({ match = { class = "([Tt]hunar)", title = "File Operation Progress" }, center = true })
wr({ match = { class = "([Tt]hunar)", title = "Confirm to replace files" }, center = true })
wr({ match = { title = "^(Keybindings)$" }, center = true })


-- Idle inhibit for fullscreen
wr({ match = { fullscreen = true }, idle_inhibit = "fullscreen" })

-- Workspace assignment
wr({ match = { class = "^(kitty|Alacritty)$" }, workspace = "1" })
wr({ match = { class = "^([Tt]hunar)$" }, workspace = "2" })
wr({
  match = { class = "^(firefox|Firefox|org.mozilla.firefox|Navigator|[Hh]elium|helium-browser)$" },
  workspace = "3",
})
wr({ match = { class = "^(VSCodium|Code|dev.zed.Zed|[Cc]ursor|jetbrains-webstorm)$" }, workspace = "4" })
wr({ match = { class = "^(jetbrains-air|figma-linux|[Gg]imp-2.10|Inkscape|postman)$" }, workspace = "5" })
wr({ match = { class = "^(vlc|libreoffice|DBeaver|beekeeper-studio)$" }, workspace = "6" })
wr({ match = { class = "^(VirtualBox Manager)$" }, workspace = "8" })
wr({ match = { class = "^(meld|Meld)$" }, workspace = "10" })

-- Float
wr({ match = { class = "^(org.kde.polkit-kde-authentication-agent-1)$" }, float = true })
wr({ match = { class = "([Tt]hunar)", title = "File Operation Progress" }, float = true })
wr({ match = { class = "([Tt]hunar)", title = "Confirm to replace files" }, float = true })
wr({ match = { class = "xdg-desktop-portal-gtk" }, float = true })
wr({ match = { class = "org.gnome.Calculator", title = "Calculator" }, float = true })
wr({ match = { class = "(VSCodium|code-oss|dev.zed.Zed|[Cc]ursor)", title = "Add Folder to Workspace" }, float = true })
wr({ match = { class = "^([Rr]ofi)$" }, float = true })
wr({ match = { class = "^(eog|org.gnome.Loupe)$" }, float = true })
wr({ match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol|com.saivert.pwvucontrol)$" }, float = true })
wr({ match = { class = "^(nwg-look|qt5ct|qt6ct)$" }, float = true })
wr({ match = { class = "^(mpv|com.github.rafostar.Clapper)$" }, float = true })
wr({ match = { class = "^(nm-applet|nm-connection-editor|blueman-manager)$" }, float = true })
wr({
  match = { class = "^(gnome-system-monitor|org.gnome.SystemMonitor|io.missioncenter.MissionCenter)$" },
  float = true,
})
wr({ match = { class = "^([Yy]ad)$" }, float = true })
wr({ match = { class = "^(wihotspot(-gui)?)$" }, float = true })
wr({ match = { class = "^(evince)$" }, float = true })
wr({ match = { class = "^(file-roller|org.gnome.FileRoller)$" }, float = true })
wr({ match = { class = "^([Bb]aobab|org.gnome.[Bb]aobab)$" }, float = true })
wr({ match = { title = "Kvantum Manager" }, float = true })
wr({ match = { class = "^([Ss]team)$", title = "^((?![Ss]team).*| [Ss]team [Ss]ettings)$" }, float = true })
wr({ match = { class = "^([Qq]alculate-gtk)$" }, float = true })
wr({ match = { class = "^([Ff]erdium)$" }, float = true })
wr({ match = { title = "^(Picture-in-Picture)$" }, float = true })
wr({ match = { title = "^(ROG Control)$" }, float = true })
wr({ match = { title = "^(hyprgui)$" }, float = true })
wr({ match = { class = "^([Ff]lameshot|[Dd]menu)$" }, float = true })
wr({ match = { class = "^(copyq)$" }, float = true })
wr({ match = { class = "^([Mm]eld)$" }, float = true })
wr({ match = { class = "^(VirtualBox)$" }, float = true })
wr({ match = { class = "^([Tt]ransmission-gtk|Transmission-gtk)$" }, float = true })
wr({ match = { class = "^(ssh-askpass)$" }, float = true })
wr({ match = { title = "^(pinentry)$" }, float = true })
wr({ match = { class = "^([Zz]enity)$" }, float = true })
wr({ match = { class = "^(Mousepad)$" }, float = true })
wr({ match = { class = "^(Gedit)$" }, float = true })
wr({ match = { class = "^(Xed)$" }, float = true })
wr({ match = { class = "^([Aa]udacious)$" }, float = true })
wr({ match = { class = "^(Lxappearance)$" }, float = true })
wr({ match = { class = "^(GParted)$" }, float = true })
wr({ match = { class = "^(Synaptic)$" }, float = true })
wr({ match = { class = "^(Xfce4-power-manager-settings)$" }, float = true })
wr({ match = { class = "^(polkit-gnome-authentication-agent-1)$" }, float = true })
wr({ match = { class = "^(Xfce4-appfinder)$" }, float = true })
wr({ match = { class = "^(Nitrogen)$" }, float = true })
wr({ match = { class = "^(gcolor2|gcolor3)$" }, float = true })
wr({ match = { class = "^(TelegramDesktop)$" }, float = true })
wr({ match = { class = "^(Toolkit)$" }, float = true })
wr({ match = { class = "^(code-url-handler|VSCodium-url-handler)$" }, float = true })
wr({ match = { class = "^(Engrampa|Xarchiver)$" }, float = true })
wr({ match = { class = "^(Galculator|gcolor2|gcolor3|[Yy]ad|[Zz]enity)$" }, center = true })
wr({ match = { class = "^(file-roller|Engrampa|GParted)$" }, center = true })
wr({
  match = { title = "^(Picture-in-Picture)$" },
  move = { "72%", "7%" },
  size = { "26%", "15%" },
  pin = true,
  keep_aspect_ratio = true,
})

-- Size
wr({
  match = { class = "^(gnome-system-monitor|org.gnome.SystemMonitor|io.missioncenter.MissionCenter)$" },
  size = { "70%", "70%" },
})
wr({ match = { class = "^(xdg-desktop-portal-gtk)$" }, size = { "70%", "70%" } })
wr({ match = { title = "Kvantum Manager" }, size = { "60%", "70%" } })
wr({ match = { class = "^(qt6ct)$" }, size = { "60%", "70%" } })
wr({ match = { class = "^(evince|wihotspot(-gui)?)$" }, size = { "70%", "70%" } })
wr({ match = { class = "^(file-roller|org.gnome.FileRoller)$" }, size = { "60%", "70%" } })
wr({ match = { class = "^([Ww]hatsapp-for-linux)$" }, size = { "60%", "70%" } })
wr({ match = { class = "^([Ff]erdium)$" }, size = { "60%", "70%" } })
wr({ match = { title = "^(ROG Control)$" }, size = { "60%", "70%" } })
wr({ match = { title = "^(hyprgui)$" }, size = { "60%", "70%" } })

-- GameMode: toggled at runtime via hyprctl (see GameMode.sh)
local gamemodeOpacity = hl.window_rule({
  name = "gamemode-opacity",
  match = { class = ".*" },
  opacity = "1.0 override 1.0 override 1.0 override",
})
gamemodeOpacity:set_enabled(false)
