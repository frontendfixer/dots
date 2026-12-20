// █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
// █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
// Lakshmikanta Patra · https://github.com/frontendfixer/dots

import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Plugin
import "Timing.js" as Timing

BarWidget {
  id: root

  moduleName: "lakshmi.theme-schedule"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool popupOpen: false
  readonly property var schedule: Plugin.Schedule
  readonly property bool lightDisplay: schedule.lightMode
  readonly property string sun: "󰖙"
  readonly property string moon: "󰖔"

  function close() { popupOpen = false }

  function open() {
    schedule.refreshThemes()
    schedule.refreshNightLight()
    popupOpen = true
  }

  onBarChanged: if (bar) schedule.start()
  Component.onCompleted: if (bar) schedule.start()

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.lightDisplay ? root.sun : root.moon
    tooltipText: strings.t("tooltip")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.schedule.setMode(root.lightDisplay ? "dark" : "light")
      else if (mouseButton === Qt.LeftButton) root.popupOpen ? root.close() : root.open()
    }
  }

  Loader {
    id: cardLoader
    active: root.bar !== null
    sourceComponent: KeyboardPanel {
      id: popup
      anchorItem: root
      bar: root.bar
      owner: root
      open: root.popupOpen
      contentWidth: fittedContentWidth(Style.space(404))
      contentHeight: fittedContentHeight(themeField ? Style.space(346) : body.implicitHeight)
      focusTarget: autoButton

      readonly property color actionColor: Commons.Color.accent
      // At this luminance, black and white have equal contrast.
      readonly property color actionLabelColor: Commons.Util.luminance(actionColor) > 0.1791
        ? "#000000" : "#ffffff"
      readonly property color actionTint: Commons.Util.alpha(actionColor, 0.14)
      readonly property color actionHighlight: Commons.Util.alpha(actionColor, 0.25)

      property string validationMessage: ""
      property string themeField: ""
      readonly property var filteredThemes: {
        const query = search.text.trim().toLowerCase()
        return query ? root.schedule.themes.filter(theme =>
          theme.label.toLowerCase().includes(query) || theme.value.includes(query)) : root.schedule.themes
      }

      function pickTheme(field) {
        search.clear()
        themeField = field
        Qt.callLater(() => {
          if (themeField !== field) return
          const index = root.schedule.themes.findIndex(theme => theme.value === root.schedule.config[field])
          themeList.currentIndex = index >= 0 ? index : (themeList.count > 0 ? 0 : -1)
          themeList.forceLayout()
          if (themeList.currentIndex >= 0) themeList.positionViewAtIndex(themeList.currentIndex, ListView.Contain)
          search.forceActiveFocus()
        })
      }

      function closePicker() {
        const trigger = themeField === "lightTheme" ? lightThemeButton : darkThemeButton
        themeField = ""
        trigger.forceActiveFocus()
      }

      function selectTheme(value) {
        root.schedule.selectTheme(themeField, value)
        closePicker()
      }

      onOpenChanged: {
        if (!open) {
          lightTime.commit(false)
          darkTime.commit(false)
        }
        themeField = ""
        validationMessage = ""
        lightTime.reset()
        darkTime.reset()
      }

      component TimeEntry: TextField {
        id: timeEntry
        required property string field
        required property string accessibleLabel
        property bool dirty: false
        Layout.preferredWidth: Style.space(88)
        foreground: Commons.Color.popups.text
        maximumLength: 5
        selectByMouse: true
        inputMethodHints: Qt.ImhFormattedNumbersOnly
        horizontalAlignment: TextInput.AlignHCenter
        Accessible.name: accessibleLabel
        onActiveFocusChanged: if (activeFocus) selectAll()
        onTextEdited: {
          dirty = true
          popup.validationMessage = ""
        }
        onEditingFinished: if (popup.open) commit(true)
        Keys.onEscapePressed: {
          reset()
          popup.validationMessage = ""
          autoButton.forceActiveFocus()
        }

        function reset() {
          dirty = false
          text = root.schedule.config[field]
        }

        function commit(reportError) {
          if (!dirty) return
          const input = text.trim().replace(/^(\d):/, "0$1:")
          const valid = root.schedule.setTime(field, input)
          if (reportError) popup.validationMessage = valid ? "" : "invalid"
          reset()
        }

        Connections {
          target: root.schedule
          function onConfigChanged() {
            if (!timeEntry.dirty) timeEntry.reset()
          }
        }
      }

      component Label: Text {
        textFormat: Text.PlainText
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        elide: Text.ElideRight
      }

      component ModeButton: Button {
        required property string mode
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        bordered: true
        focusable: true
        active: root.schedule.config.mode === mode
        Accessible.role: Accessible.RadioButton
        Accessible.checkable: true
        Accessible.checked: active
        text: strings.t(mode)
        foreground: active ? popup.actionLabelColor : Commons.Color.popups.text
        color: active ? popup.actionColor
          : hot || activeFocus ? popup.actionTint : background
        onClicked: root.schedule.setMode(mode)
      }

      component ThemeButton: Button {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        bordered: true
        leftAlign: true
        focusable: true
        foreground: popup.actionColor
        color: hot || activeFocus ? popup.actionHighlight : popup.actionTint
      }

      component ActionToggle: Toggle {
        Layout.fillWidth: true
        foreground: checked ? popup.actionColor : Commons.Color.popups.text
        color: checked ? (_hot || activeFocus ? popup.actionHighlight : popup.actionTint)
          : Style.controlFill(activeFocus, _hot, foreground, accent)
      }

      Flickable {
        anchors.fill: parent
        visible: popup.themeField === ""
        clip: true
        contentHeight: body.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        Keys.onEscapePressed: root.close()

        ColumnLayout {
          id: body
          width: parent.width
          spacing: Style.space(12)

          RowLayout {
            Layout.fillWidth: true
            spacing: Style.space(10)

            Label {
              text: root.lightDisplay ? root.sun : root.moon
              color: Commons.Color.accent
              font.pixelSize: Style.font.icon
            }

            ColumnLayout {
              Layout.fillWidth: true
              spacing: Style.space(3)

              Label {
                Layout.fillWidth: true
                text: strings.t("title")
                font.pixelSize: Style.font.subtitle
                font.bold: true
              }

              Label {
                Layout.fillWidth: true
                visible: root.schedule.currentTheme !== ""
                text: strings.t("activeTheme").arg(Timing.themeLabel(root.schedule.currentTheme))
                font.pixelSize: Style.font.caption
                opacity: 0.75
              }
            }
          }

          RowLayout {
            Layout.fillWidth: true
            spacing: Style.space(4)

            ModeButton { id: autoButton; mode: "auto"; iconText: "󰔚" }
            ModeButton { mode: "light"; iconText: root.sun }
            ModeButton { mode: "dark"; iconText: root.moon }
          }

          Label {
            Layout.fillWidth: true
            text: root.schedule.applying ? strings.t("applying")
              : root.schedule.config.mode !== "auto" ? strings.t("manual")
              : root.schedule.daylight ? strings.t("nextDark").arg(root.schedule.config.darkStart)
              : strings.t("nextLight").arg(root.schedule.config.lightStart)
            font.pixelSize: Style.font.caption
            opacity: 0.75
          }

          ColumnLayout {
            Layout.fillWidth: true
            spacing: Style.space(4)

            ActionToggle {
              Layout.preferredHeight: Style.space(36)
              label: strings.t("nightLight")
              checked: root.schedule.nightLightOn
              enabled: root.schedule.nightLightKnown && !root.schedule.nightLightBusy
              onClicked: root.schedule.toggleNightLight()
            }

            ActionToggle {
              label: strings.t("nightLightAuto")
              description: strings.t("nightLightAutoDescription")
              checked: root.schedule.config.nightLightAuto
              onClicked: root.schedule.setNightLightAuto(!checked)
            }
          }

          Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Commons.Color.popups.text
            opacity: 0.15
          }

          Label {
            text: strings.t("settings")
            font.bold: true
          }

          GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Style.space(5)
            columnSpacing: Style.space(8)

            Label { text: strings.t("light"); font.pixelSize: Style.font.caption }
            Label { text: strings.t("start"); font.pixelSize: Style.font.caption }

            ThemeButton {
              id: lightThemeButton
              iconText: root.sun
              text: Timing.themeLabel(root.schedule.config.lightTheme)
              onClicked: popup.pickTheme("lightTheme")
            }

            TimeEntry {
              id: lightTime
              field: "lightStart"
              accessibleLabel: strings.t("lightStart")
            }

            Label { text: strings.t("dark"); font.pixelSize: Style.font.caption }
            Item { implicitHeight: 1 }

            ThemeButton {
              id: darkThemeButton
              iconText: root.moon
              text: Timing.themeLabel(root.schedule.config.darkTheme)
              onClicked: popup.pickTheme("darkTheme")
            }

            TimeEntry {
              id: darkTime
              field: "darkStart"
              accessibleLabel: strings.t("darkStart")
            }
          }

          Label {
            Layout.fillWidth: true
            visible: text !== ""
            text: popup.validationMessage ? strings.t(popup.validationMessage)
              : root.schedule.saveFailed ? strings.t("saveFailed")
              : root.schedule.themeListFailed ? strings.t("themeListFailed")
              : root.schedule.nightLightFailed ? strings.t("nightLightFailed")
              : root.schedule.failedTheme === root.schedule.targetTheme
              && root.schedule.currentTheme !== root.schedule.targetTheme ? strings.t("failed")
              : root.schedule.themeUnavailable ? strings.t("unavailable") : ""
            color: Commons.Color.urgent
            wrapMode: Text.Wrap
            elide: Text.ElideNone
          }

        }
      }

      ColumnLayout {
        id: picker
        anchors.fill: parent
        visible: popup.themeField !== ""
        spacing: Style.space(8)

        RowLayout {
          id: pickerHeader
          Layout.fillWidth: true

          Button {
            iconText: Commons.I18n.rightToLeft ? "󰁔" : "󰁍"
            tooltipText: strings.t("back")
            Accessible.name: strings.t("back")
            foreground: Commons.Color.popups.text
            focusable: true
            onClicked: popup.closePicker()
          }

          Label {
            Layout.fillWidth: true
            text: strings.t(popup.themeField === "lightTheme" ? "pickLight" : "pickDark")
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }

          Label {
            text: popup.themeField === "lightTheme" ? root.sun : root.moon
            color: Commons.Color.accent
            font.pixelSize: Style.font.icon
          }
        }

        Label {
          Layout.fillWidth: true
          visible: (popup.themeField === "lightTheme") !== root.schedule.lightMode
          text: strings.t("previewManual")
          font.pixelSize: Style.font.caption
          wrapMode: Text.Wrap
          elide: Text.ElideNone
          opacity: 0.75
        }

        TextField {
          id: search
          Layout.fillWidth: true
          placeholderText: strings.t("search")
          foreground: Commons.Color.popups.text
          Accessible.name: placeholderText
          Keys.onEscapePressed: popup.closePicker()
          Keys.onDownPressed: if (themeList.count) themeList.forceActiveFocus()
          onAccepted: if (themeList.currentItem) popup.selectTheme(themeList.currentItem.modelData.value)
          onTextEdited: {
            themeList.currentIndex = themeList.count ? 0 : -1
            themeList.positionViewAtBeginning()
          }
        }

        Label {
          Layout.fillWidth: true
          Layout.fillHeight: true
          visible: themeList.count === 0
          verticalAlignment: Text.AlignVCenter
          horizontalAlignment: Text.AlignHCenter
          text: strings.t(root.schedule.themeListFailed ? "themeListFailed"
            : root.schedule.themes.length ? "noMatches" : "noThemes")
          opacity: 0.75
        }

        ListView {
          id: themeList
          Layout.fillWidth: true
          Layout.fillHeight: true
          Layout.minimumHeight: 0
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          visible: count > 0
          spacing: Style.space(3)
          model: popup.filteredThemes

          Keys.onEscapePressed: popup.closePicker()
          Keys.onReturnPressed: if (currentItem) popup.selectTheme(currentItem.modelData.value)
          Keys.onEnterPressed: if (currentItem) popup.selectTheme(currentItem.modelData.value)

          delegate: Button {
            required property var modelData
            width: ListView.view.width
            leftAlign: true
            foreground: selected ? popup.actionColor : Commons.Color.popups.text
            color: hot ? popup.actionHighlight : selected ? popup.actionTint : background
            text: modelData.label
            iconText: selected ? "󰄬" : "󰏘"
            bordered: selected
            height: Math.max(implicitHeight, Style.space(34))
            selected: root.schedule.config[popup.themeField] === modelData.value
            hasCursor: ListView.isCurrentItem && themeList.activeFocus
            onClicked: popup.selectTheme(modelData.value)
          }
        }
      }
    }
  }
}
