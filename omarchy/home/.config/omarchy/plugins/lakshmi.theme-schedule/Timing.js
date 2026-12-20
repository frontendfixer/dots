.pragma library
// █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
// █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
// Lakshmikanta Patra · https://github.com/frontendfixer/dots


function validTime(value) {
  return typeof value === "string" && /^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(value)
}

function lightAt(time, lightStart, darkStart) {
  return lightStart < darkStart
    ? time >= lightStart && time < darkStart
    : time >= lightStart || time < darkStart
}

function validTheme(value) {
  return typeof value === "string" && /^[a-z0-9][a-z0-9_.-]{0,127}$/.test(value)
}

function themeLabel(value) {
  return value.replace(/(^|-)([a-z])/g, (_, prefix, letter) => prefix + letter.toUpperCase()).replace(/-/g, " ")
}
