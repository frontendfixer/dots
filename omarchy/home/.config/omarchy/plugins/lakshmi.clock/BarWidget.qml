// █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
// █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
// Lakshmikanta Patra · https://github.com/frontendfixer/dots

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

// Plain HH:MM:SS clock. Display-only: no click handling, no popup, no IPC.
BarWidget {
  id: root
  moduleName: "lakshmi.clock"

  readonly property string displayText: Qt.formatDateTime(clock.date, "HH:mm:ss")
  readonly property int fontSize: setting("fontSize", 18)

  implicitWidth: label.implicitWidth + Style.spaceReal(12)
  implicitHeight: Style.bar.sizeHorizontal

  SystemClock {
    id: clock
    precision: SystemClock.Seconds
  }

  Text {
    id: label
    text: root.displayText
    anchors.centerIn: parent
    color: root.bar ? root.bar.barForeground : Color.foreground
    font.family: root.bar ? root.bar.fontFamily : Style.font.family
    font.pixelSize: root.fontSize
    font.bold: true
    renderType: Text.NativeRendering
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
  }
}