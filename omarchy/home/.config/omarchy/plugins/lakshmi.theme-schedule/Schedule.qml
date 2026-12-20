// █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
// █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
// Lakshmikanta Patra · https://github.com/frontendfixer/dots

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "Timing.js" as Timing

QtObject {
  id: root

  readonly property string homeDir: Quickshell.env("HOME")
  readonly property var defaults: ({
    mode: "auto", lightTheme: "lupine", darkTheme: "tokyo-night",
    lightStart: "07:00", darkStart: "19:00", nightLightAuto: false
  })
  property var config: defaults
  property var themes: []
  property string currentTheme: ""
  property string localTime: Qt.formatTime(new Date(), "HH:mm")
  property bool ready: false
  property bool currentReady: false
  property bool initialized: false
  property string failedTheme: ""
  property bool saveFailed: false
  readonly property bool daylight: Timing.lightAt(localTime, config.lightStart, config.darkStart)
  readonly property bool lightMode: config.mode === "auto" ? daylight : config.mode === "light"
  readonly property string targetTheme: lightMode ? config.lightTheme : config.darkTheme
  property string pendingTheme: ""
  property bool themeListFailed: false
  readonly property bool applying: pendingTheme !== ""
  readonly property bool themeUnavailable: themes.length > 0 && !themes.some(theme => theme.value === targetTheme)

  property bool nightLightOn: false
  property bool nightLightKnown: false
  property bool nightLightFailed: false
  property var nightLightRequest: null
  property var nightLightApplied: null
  readonly property bool nightLightBusy: nightLightRequest !== null || nightLightApplied !== null
  readonly property var nightLightTarget: {
    if (!ready || !currentReady || applying || !config.nightLightAuto
        || currentTheme !== targetTheme) return null
    return !lightMode
  }

  function refreshNightLight() {
    if (!nightLightStatus.running && !nightLightToggle.running) nightLightStatus.running = true
  }

  function setNightLightAuto(value) {
    if (!value) nightLightRequest = null
    nightLightFailed = false
    save(Object.assign({}, config, { nightLightAuto: value }))
  }

  function toggleNightLight() {
    if (!nightLightKnown || nightLightBusy) return
    if (config.nightLightAuto) setNightLightAuto(false)
    requestNightLight(!nightLightOn)
  }

  function requestNightLight(value) {
    nightLightFailed = false
    nightLightRequest = value
    refreshNightLight()
  }

  onNightLightTargetChanged: {
    if (nightLightTarget !== null) requestNightLight(nightLightTarget)
    else if (config.nightLightAuto) nightLightRequest = null
  }

  function readNightLight(exitCode, output) {
    let enabled
    try {
      enabled = JSON.parse(output).enabled
    } catch (error) {
      enabled = undefined
    }
    nightLightKnown = exitCode === 0 && typeof enabled === "boolean"
    if (!nightLightKnown) {
      nightLightFailed = true
      nightLightRequest = null
      nightLightApplied = null
      return
    }
    nightLightOn = enabled
    if (nightLightApplied !== null) {
      nightLightFailed = nightLightApplied !== nightLightOn
      nightLightApplied = null
    }
    if (nightLightRequest === null) return
    const requested = nightLightRequest
    nightLightRequest = null
    if (requested === nightLightOn) return
    nightLightApplied = requested
    nightLightToggle.running = true
  }

  function start() {
    if (initialized) return
    initialized = true
    refreshThemes()
  }

  function refreshThemes() {
    if (!listProcess.running) listProcess.running = true
  }

  function loadConfig(text) {
    try {
      const stored = JSON.parse(text)
      const validTimes = Timing.validTime(stored.lightStart) && Timing.validTime(stored.darkStart)
        && stored.lightStart !== stored.darkStart
      config = {
        mode: ["auto", "light", "dark"].includes(stored.mode) ? stored.mode : defaults.mode,
        lightTheme: Timing.validTheme(stored.lightTheme) ? stored.lightTheme : defaults.lightTheme,
        darkTheme: Timing.validTheme(stored.darkTheme) ? stored.darkTheme : defaults.darkTheme,
        lightStart: validTimes ? stored.lightStart : defaults.lightStart,
        darkStart: validTimes ? stored.darkStart : defaults.darkStart,
        nightLightAuto: stored.nightLightAuto === true
      }
    } catch (error) {
      console.warn("Theme Schedule: invalid settings", error)
    }
    ready = true
    reconcile()
  }

  function save(next) {
    if (!ready) return
    failedTheme = ""
    saveFailed = false
    config = next
    settingsFile.setText(JSON.stringify(next, null, 2) + "\n")
    Qt.callLater(reconcile)
  }

  function setMode(mode) {
    save(Object.assign({}, config, { mode: mode }))
  }

  function selectTheme(field, value) {
    if (!themes.some(theme => theme.value === value)) return
    const mode = field === "lightTheme" ? "light" : "dark"
    const next = Object.assign({}, config, { [field]: value })
    if ((mode === "light") !== lightMode) next.mode = mode
    save(next)
  }

  function setTime(field, value) {
    const other = field === "lightStart" ? "darkStart" : "lightStart"
    if (!Timing.validTime(value) || value === config[other]) return false
    if (value !== config[field]) save(Object.assign({}, config, { [field]: value }))
    return true
  }

  function readCurrentTheme(value) {
    const theme = value.trim()
    if (!Timing.validTheme(theme)) {
      if (pendingTheme && !applyProcess.running) currentReadRetry.restart()
      return
    }
    currentReadRetry.stop()
    const external = ready && currentReady && theme !== currentTheme
      && theme !== pendingTheme && theme !== targetTheme
    currentTheme = theme
    currentReady = true
    if (external) {
      const field = lightMode ? "lightTheme" : "darkTheme"
      save(Object.assign({}, config, { [field]: theme }))
    }
    if (!applyProcess.running && pendingTheme) {
      if (theme === pendingTheme) failedTheme = ""
      else if (!external) failedTheme = pendingTheme
      pendingTheme = ""
    }
    Qt.callLater(reconcile)
  }

  function tick() {
    localTime = Qt.formatTime(new Date(), "HH:mm")
    reconcile()
  }

  function reconcile() {
    if (!initialized || !ready || !currentReady || !themes.length
        || applying || themeUnavailable || targetTheme === failedTheme
        || targetTheme === currentTheme) return
    pendingTheme = targetTheme
    applyProcess.command = ["omarchy", "theme", "set", pendingTheme]
    applyProcess.running = true
  }

  onTargetThemeChanged: {
    failedTheme = ""
    Qt.callLater(reconcile)
  }

  property Timer clock: Timer {
    interval: 5000
    repeat: true
    running: root.initialized
    onTriggered: root.tick()
  }

  property FileView settingsFile: FileView {
    path: root.initialized ? root.homeDir + "/.config/omarchy/theme-schedule.json" : ""
    printErrors: false
    atomicWrites: true
    onLoaded: root.loadConfig(text())
    onLoadFailed: {
      root.ready = true
      root.reconcile()
    }
    onSaveFailed: root.saveFailed = true
  }

  property Timer currentReadRetry: Timer {
    interval: 150
    onTriggered: {
      root.failedTheme = root.pendingTheme
      root.pendingTheme = ""
      root.currentFile.reload()
    }
  }

  property FileView currentFile: FileView {
    path: root.initialized ? root.homeDir + "/.local/state/omarchy/current/theme.name" : ""
    watchChanges: root.initialized
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.readCurrentTheme(text())
    onLoadFailed: {
      if (!root.applyProcess.running && root.pendingTheme) {
        root.failedTheme = root.pendingTheme
        root.pendingTheme = ""
      }
    }
  }

  property Process listProcess: Process {
    command: ["omarchy", "theme", "list", "--folders"]
    stdout: StdioCollector { id: themeOutput }
    onExited: function(exitCode) {
      root.themeListFailed = exitCode !== 0
      if (exitCode !== 0) return
      root.themes = [...new Set(themeOutput.text.split(/\r?\n/).filter(Timing.validTheme))].sort().map(
        name => ({ value: name, label: Timing.themeLabel(name) }))
      root.tick()
    }
  }

  property Process nightLightStatus: Process {
    command: ["omarchy", "toggle", "nightlight", "--status"]
    stdout: StdioCollector { id: nightLightOutput }
    onExited: function(exitCode) { root.readNightLight(exitCode, nightLightOutput.text) }
  }

  property Process nightLightToggle: Process {
    command: ["omarchy", "toggle", "nightlight"]
    onExited: Qt.callLater(root.refreshNightLight)
  }

  property Process applyProcess: Process {
    onExited: function(exitCode) {
      if (exitCode !== 0) root.failedTheme = root.pendingTheme
      root.currentFile.reload()
    }
  }
}
