import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.Commons as Commons
import qs.Ui
import "NerdIconSearch.js" as NerdIconSearch
import "NerdIconsState.js" as NerdIconsState

Item {
  id: root

  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property string pluginDir: {
    var u = Qt.resolvedUrl(".").toString()
    if (u.startsWith("file://")) u = u.slice(7)
    if (u.endsWith("/")) u = u.slice(0, -1)
    return u
  }
  property var shell: null
  property var manifest: null

  property bool opened: false
  property string filterText: ""
  property int selectedIndex: 0
  property bool cursorActive: false
  property var icons: []
  property var filteredIcons: []
  property var iconByGlyph: ({})

  property string clipboardMode: "insert"
  property string recentsShortcuts: "alt"
  property var configExtras: ({})
  readonly property bool copyOnly: root.clipboardMode === "copy"
  property var recents: []
  property var recentIcons: []
  readonly property int maxRecents: 8

  readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || ((Quickshell.env("HOME") || "") + "/.config")) + "/omarchy/nerd-icons.json"
  readonly property string statePath: (Quickshell.env("XDG_STATE_HOME") || ((Quickshell.env("HOME") || "") + "/.local/state")) + "/omarchy/nerd-icons.json"

  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property var borderSpec: Commons.Border.surfaceSpec("menu", "border", border, Math.max(1, Commons.Style.space(2)))
  property color scrim: Commons.Color.menu.scrim
  property color selectedBackground: Commons.Color.menu.selectedBackground
  property color selectedText: Commons.Color.menu.selectedText
  readonly property int cornerRadius: Commons.Style.cornerRadius
  property string fontFamily: Commons.Style.font.menuFamily
  property int contentMargin: Commons.Style.spacing.panelPadding
  property int headerHeight: Math.max(Commons.Style.space(34), Commons.Style.font.title + Commons.Style.spacing.controlPaddingY * 2)
  property int contentSpacing: Commons.Style.spacing.md
  property int cardWidth: Math.min(Commons.Style.space(420), panel.width - Commons.Style.gapsOut * 2)
  property int cardHeight: Math.min(Commons.Style.space(520), panel.height - Commons.Style.gapsOut * 2)

  property int cellWidth: Math.max(Commons.Style.space(44), Commons.Style.font.display + Commons.Style.spacing.md)
  property int cellHeight: Math.max(Commons.Style.space(44), Commons.Style.font.display + Commons.Style.spacing.md)
  property int columns: Math.floor((cardWidth - contentMargin * 2) / cellWidth)
  readonly property bool showRecents: root.filterText === "" && root.recentIcons.length > 0
  readonly property int recentsLabelHeight: Math.ceil(Commons.Style.font.caption * 1.5)
  readonly property int recentsHeight: root.recentsLabelHeight + Commons.Style.space(4) + root.cellHeight
  readonly property int footerHeight: Math.max(Commons.Style.space(24), Commons.Style.font.body + Commons.Style.space(4))
  onColumnsChanged: root.resolveRecents()

  function open(payloadJson) {
    root.resolveRecents()
    root.opened = true
    root.filterText = ""
    root.selectedIndex = 0
    root.cursorActive = true
    root.rebuildDisplay()
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "zafon.nerd-icons")
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  function applyConfig(raw) {
    var parsed = NerdIconsState.parseConfig(raw)
    root.clipboardMode = parsed.clipboardMode
    root.recentsShortcuts = parsed.recentsShortcuts
    root.configExtras = parsed.extras || ({})
  }

  function saveConfig() {
    configFile.setText(NerdIconsState.serializeConfig(root.clipboardMode, root.recentsShortcuts, root.configExtras))
  }

  function toggleCopyOnly() {
    root.clipboardMode = root.copyOnly ? "insert" : "copy"
    root.saveConfig()
  }

  function applyState(raw) {
    root.recents = NerdIconsState.parseRecents(raw, root.maxRecents)
    root.resolveRecents()
  }

  function recentLimit() {
    return Math.min(root.maxRecents, Math.max(1, root.columns))
  }

  function resolveRecents() {
    root.recentIcons = NerdIconsState.resolveRecents(root.recents, root.icons, root.recentLimit())
  }

  function saveRecents() {
    stateFile.setText(NerdIconsState.serializeRecents(root.recents, root.maxRecents))
  }

  function keywordFor(icon) {
    var item = root.iconByGlyph["$" + icon]
    return item && typeof item.k === "string" ? item.k : ""
  }

  function rememberRecent(icon, keyword) {
    if (!icon) return
    var valid = NerdIconsState.resolveRecents(root.recents, root.icons, root.maxRecents)
    root.recents = NerdIconsState.addRecent(valid, icon, keyword || root.keywordFor(icon), root.maxRecents)
    root.resolveRecents()
    root.saveRecents()
  }

  function loadIcons(raw) {
    root.icons = NerdIconSearch.parseNerdIcons(raw)
    var byGlyph = {}
    for (var i = 0; i < root.icons.length; i++) {
      var item = root.icons[i]
      if (item && typeof item.e === "string" && item.e !== "") byGlyph["$" + item.e] = item
    }
    root.iconByGlyph = byGlyph
    root.resolveRecents()
    if (root.opened) root.rebuildDisplay()
  }

  function rebuildDisplay() {
    var out = NerdIconSearch.filterNerdIcons(root.icons, root.filterText, 500)
    root.filteredIcons = out

    displayModel.clear()
    for (var j = 0; j < out.length; j++) {
      displayModel.append({ icon: out[j].e, keyword: out[j].k || "", index: j })
    }

    if (displayModel.count === 0) selectedIndex = 0
    else if (selectedIndex >= displayModel.count) selectedIndex = displayModel.count - 1
    else if (selectedIndex < 0) selectedIndex = 0
    cursorActive = displayModel.count > 0

    Qt.callLater(function() {
      if (displayModel.count > 0) resultGrid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
    })
  }

  function select(delta) {
    if (displayModel.count === 0) return
    if (!cursorActive) {
      cursorActive = true
      selectedIndex = delta < 0 ? displayModel.count - 1 : 0
    } else {
      selectedIndex = (selectedIndex + delta + displayModel.count) % displayModel.count
    }
    resultGrid.positionViewAtIndex(selectedIndex, GridView.Contain)
  }

  function selectRow(delta) {
    if (displayModel.count === 0) return
    if (!cursorActive) {
      cursorActive = true
      selectedIndex = delta < 0 ? displayModel.count - 1 : 0
      resultGrid.positionViewAtIndex(selectedIndex, GridView.Contain)
      return
    }
    var newIndex = selectedIndex + delta * columns
    if (newIndex < 0) newIndex = 0
    if (newIndex >= displayModel.count) newIndex = displayModel.count - 1
    selectedIndex = newIndex
    resultGrid.positionViewAtIndex(selectedIndex, GridView.Contain)
  }

  function selectPage(delta) {
    if (displayModel.count === 0) return
    if (!cursorActive) {
      cursorActive = true
      selectedIndex = delta < 0 ? displayModel.count - 1 : 0
      resultGrid.positionViewAtIndex(selectedIndex, GridView.Contain)
      return
    }
    var visibleRows = Math.max(1, Math.floor(resultGrid.height / cellHeight))
    var newIndex = selectedIndex + delta * columns * visibleRows
    if (newIndex < 0) newIndex = 0
    if (newIndex >= displayModel.count) newIndex = displayModel.count - 1
    selectedIndex = newIndex
    resultGrid.positionViewAtIndex(selectedIndex, GridView.Contain)
  }

  function setFilter(nextFilter) {
    root.filterText = nextFilter
    root.selectedIndex = 0
    root.cursorActive = true
    root.rebuildDisplay()
  }

  function activateIndex(index) {
    if (index < 0 || index >= displayModel.count) return
    var row = displayModel.get(index)
    root.applySelected(row.icon, row.keyword)
  }

  function activateRecent(index) {
    if (index < 0 || index >= root.recentIcons.length) return false
    var item = root.recentIcons[index]
    root.applySelected(item.e, item.k)
    return true
  }

  function applySelected(icon, keyword) {
    if (!icon) return
    root.rememberRecent(icon, keyword || root.keywordFor(icon))
    root.dismiss()
    Quickshell.execDetached([root.pluginDir + "/insert.sh", icon, root.clipboardMode])
  }

  function digitIndexForKey(key, text) {
    var match = /^[1-8]$/.exec(String(text || ""))
    if (match) return Number(match[0]) - 1
    var keys = [Qt.Key_1, Qt.Key_2, Qt.Key_3, Qt.Key_4, Qt.Key_5, Qt.Key_6, Qt.Key_7, Qt.Key_8]
    return keys.indexOf(key)
  }

  function handleRecentShortcut(event) {
    if (!root.showRecents || root.recentsShortcuts === "off") return false
    var modifiers = event.modifiers
    if (root.recentsShortcuts === "alt") {
      if ((modifiers & Qt.AltModifier) === 0) return false
      if ((modifiers & (Qt.ControlModifier | Qt.MetaModifier)) !== 0) return false
      var altDigit = root.digitIndexForKey(event.key, event.text)
      if (altDigit < 0) return false
      if (altDigit < root.recentIcons.length) root.activateRecent(altDigit)
      return true
    }
    if (root.recentsShortcuts === "digits") {
      if ((modifiers & (Qt.AltModifier | Qt.ControlModifier | Qt.MetaModifier | Qt.ShiftModifier)) !== 0) return false
      var digit = root.digitIndexForKey(event.key, event.text)
      if (digit < 0 || digit >= root.recentIcons.length) return false
      root.activateRecent(digit)
      return true
    }
    return false
  }

  function shortcutRangeHint() {
    var count = root.recentIcons.length
    if (count <= 0 || root.recentsShortcuts === "off") return ""
    var range = count > 1 ? "1–" + count : "1"
    return root.recentsShortcuts === "digits" ? "Press " + range : "Alt+" + range
  }

  ListModel { id: displayModel }

  FileView {
    path: root.pluginDir + "/nerd-icons.json"
    onLoaded: root.loadIcons(text())
  }

  FileView {
    id: configFile
    path: root.configPath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: root.applyConfig(text())
    onLoadFailed: root.applyConfig("")
    onFileChanged: reload()
  }

  FileView {
    id: stateFile
    path: root.statePath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: root.applyState(text())
    onLoadFailed: root.applyState("")
    onFileChanged: reload()
  }
  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "zafon-nerd-icons"

    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      radius: root.cornerRadius
      anchors.centerIn: parent
      color: root.background
      borderSpec: root.borderSpec
      padding: root.contentMargin

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            if (root.filterText) root.setFilter("")
            else root.dismiss()
            event.accepted = true
          } else if (root.handleRecentShortcut(event)) {
            event.accepted = true
          } else if (Commons.Util.editsFilter(event, root.filterText)) {
            root.setFilter(Commons.Util.editedFilter(event, root.filterText))
            event.accepted = true
          } else if (event.key === Qt.Key_Left) {
            root.select(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_Right) {
            root.select(1)
            event.accepted = true
          } else if (event.key === Qt.Key_Up) {
            root.selectRow(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_Down) {
            root.selectRow(1)
            event.accepted = true
          } else if (event.key === Qt.Key_PageUp) {
            root.selectPage(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_PageDown) {
            root.selectPage(1)
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (root.cursorActive) root.activateIndex(root.selectedIndex)
            else if (displayModel.count > 0) root.cursorActive = true
            event.accepted = true
          } else if ((event.modifiers & (Qt.AltModifier | Qt.ControlModifier | Qt.MetaModifier)) === 0
            && event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127) {
            root.setFilter(root.filterText + event.text)
            event.accepted = true
          }
        }
      }

      Column {
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        spacing: root.contentSpacing

        Rectangle {
          width: parent.width
          height: root.headerHeight
          radius: root.cornerRadius
          color: "transparent"

          Text {
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: root.filterText || "Search nerd icons…"
            color: root.foreground
            opacity: root.filterText ? 1 : 0.58
            font.family: root.fontFamily
            font.pixelSize: Commons.Style.font.heading
            elide: Text.ElideRight
          }
        }

        Item {
          id: recentsSection
          visible: root.showRecents
          width: parent.width
          height: root.recentsHeight

          Column {
            anchors.fill: parent
            spacing: Commons.Style.space(4)

            Item {
              width: parent.width
              height: root.recentsLabelHeight

              Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Recents"
                textFormat: Text.PlainText
                color: root.foreground
                opacity: 0.62
                font.family: root.fontFamily
                font.pixelSize: Commons.Style.font.caption
                font.bold: true
              }

              Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.recentsShortcuts !== "off"
                textFormat: Text.PlainText
                text: root.shortcutRangeHint()
                color: root.foreground
                opacity: 0.5
                font.family: root.fontFamily
                font.pixelSize: Commons.Style.font.caption
              }
            }

            Row {
              anchors.horizontalCenter: parent.horizontalCenter
              spacing: 0

              Repeater {
                model: root.recentIcons

                delegate: Rectangle {
                  required property int index
                  required property var modelData

                  width: root.cellWidth
                  height: root.cellHeight
                  radius: root.cornerRadius
                  color: recentMouse.containsMouse ? root.selectedBackground : "transparent"

                  Text {
                    textFormat: Text.PlainText
                    text: parent.modelData.e
                    color: recentMouse.containsMouse ? root.selectedText : root.foreground
                    font.family: root.fontFamily
                    font.pixelSize: Commons.Style.font.display
                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                  }

                  Text {
                    visible: root.recentsShortcuts !== "off"
                    textFormat: Text.PlainText
                    text: String(index + 1)
                    color: recentMouse.containsMouse ? root.selectedText : root.foreground
                    opacity: recentMouse.containsMouse ? 0.9 : 0.55
                    font.family: root.fontFamily
                    font.pixelSize: Commons.Style.font.caption
                    font.bold: true
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.topMargin: Commons.Style.space(2)
                    anchors.leftMargin: Commons.Style.space(4)
                  }

                  MouseArea {
                    id: recentMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activateRecent(index)
                  }
                }
              }
            }
          }
        }

        Item {
          width: parent.width
          height: Math.max(0, parent.height - root.headerHeight - root.footerHeight
            - (root.showRecents ? root.recentsHeight : 0)
            - root.contentSpacing * (root.showRecents ? 3 : 2))

          GridView {
            id: resultGrid
            width: Math.max(1, root.columns) * root.cellWidth
            height: parent.height
            anchors.horizontalCenter: parent.horizontalCenter
            model: displayModel
            clip: true
            cellWidth: root.cellWidth
            cellHeight: root.cellHeight
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
              required property int index
              required property string icon

              readonly property bool hasCursor: root.cursorActive && index === root.selectedIndex

              width: root.cellWidth
              height: root.cellHeight
              radius: root.cornerRadius
              color: hasCursor ? root.selectedBackground : "transparent"

              Text {
                textFormat: Text.PlainText
                text: parent.icon
                color: parent.hasCursor ? root.selectedText : root.foreground
                font.family: root.fontFamily
                font.pixelSize: Commons.Style.font.display
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
              }

              MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: if (containsMouse) {
                  root.cursorActive = true
                  root.selectedIndex = index
                }
                onClicked: {
                  root.cursorActive = true
                  root.selectedIndex = index
                  root.activateIndex(index)
                }
              }
            }
          }

          Column {
            anchors.centerIn: parent
            spacing: Commons.Style.space(8)
            visible: displayModel.count === 0

            Text {
              text: "󰈉"
              color: root.selectedText
              opacity: 0.8
              font.family: root.fontFamily
              font.pixelSize: Commons.Style.font.displayLarge
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
            }

            Text {
              textFormat: Text.PlainText
              text: "No matches for “" + root.filterText + "”"
              color: root.foreground
              opacity: 0.7
              font.family: root.fontFamily
              font.pixelSize: Commons.Style.font.title
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
            }
          }
        }

        Item {
          id: copyOption
          width: parent.width
          height: root.footerHeight

          Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Commons.Style.space(8)

            Rectangle {
              id: copyCheckbox
              width: Math.max(14, Commons.Style.space(16))
              height: width
              radius: Math.min(root.cornerRadius, 4)
              anchors.verticalCenter: parent.verticalCenter
              color: root.copyOnly ? root.selectedBackground : "transparent"
              border.width: 1
              border.color: (root.copyOnly || copyMouse.containsMouse) ? root.selectedText : root.foreground

              Text {
                visible: root.copyOnly
                anchors.centerIn: parent
                text: "✓"
                textFormat: Text.PlainText
                color: root.selectedText
                font.family: root.fontFamily
                font.pixelSize: Math.max(Commons.Style.font.caption, Math.round(copyCheckbox.width * 0.72))
                font.bold: true
              }
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "Copy only (don't paste)"
              textFormat: Text.PlainText
              color: root.foreground
              opacity: copyMouse.containsMouse ? 1 : 0.8
              font.family: root.fontFamily
              font.pixelSize: Commons.Style.font.body
            }
          }

          MouseArea {
            id: copyMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleCopyOnly()
          }
        }
      }
    }
  }
}
