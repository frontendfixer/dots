# Nishi

[Lakshmikanta Patra · frontendfixer/dots](https://github.com/frontendfixer/dots)

A dark Omarchy theme based on the Dracula palette, with purple accents,
pink highlights and six static wallpapers.

## Install and apply

Run from the dots repository root on an Omarchy system.

```bash
mkdir -p "$HOME/.config/omarchy/themes/nishi"
cp -a themes/omarchy/nishi/colors.toml themes/omarchy/nishi/backgrounds "$HOME/.config/omarchy/themes/nishi/"
omarchy theme set Nishi
```

When updating an older Nishi installation, replace its backgrounds directory
first to remove retired wallpapers.

```bash
rm -r -- "$HOME/.config/omarchy/themes/nishi/backgrounds"
cp -a themes/omarchy/nishi/backgrounds "$HOME/.config/omarchy/themes/nishi/"
omarchy theme set Nishi
```

## Change wallpapers

```bash
omarchy theme bg next
```

To select a particular scene, for example the rooftop sunset, run

```bash
omarchy theme bg set "$HOME/.config/omarchy/themes/nishi/backgrounds/5-rooftop-sunset.jpg"
```

The rotation includes a torii gate at twilight, sunset grass, a night market
alley, a burning planet, a rooftop sunset and a golden castle.
The torii gate, grass and alley originals are 1366×768 and may appear softer
on larger screens. Images retain their original sizes.
