import QtQuick
import QtQuick.Window
import Consolified

Window {
    id: window
    title: "CONSOLIFIED — Minecraft Launcher"
    width: 1236
    height: 696
    minimumWidth: 824
    minimumHeight: 464
    visible: true
    color: "#0a1423"

    readonly property color foreground: "#f5f7fc"
    readonly property color accent: "#8ccbff"
    readonly property color panel: "#1a283b"
    readonly property var artwork: ["#435d82", "#422c55", "#384b6c", "#29445b"]
    readonly property var screenshotColors: ["#385168", "#35445c", "#47345c", "#34534b"]
    readonly property var servers: [
        {title: "Мой сервер", address: "play.example.net", players: "3 / 20", icon: "#4d815a"},
        {title: "Выживание с друзьями", address: "survival.example.net", players: "5 / 20", icon: "#687e95"},
        {title: "ТехноМир", address: "tech.example.net", players: "12 / 50", icon: "#687e95"}
    ]
    property int selectedInstance: 0
    property int selectedServer: 0
    property int selectedScreenshot: 0
    property string section: "instances"
    property string dialog: ""
    property date clock: new Date()

    function selectInstance(index) {
        if (index !== selectedInstance) {
            selectedInstance = index
            selectedScreenshot = 0
            selectedServer = 0
        }
    }

    function dispatch(action) {
        if (action === "screen" || (dialog === "settings" && action === "accept")) {
            if (visibility === Window.FullScreen)
                showNormal()
            else
                showFullScreen()
            return
        }

        if (dialog !== "") {
            if (action === "accept" && dialog === "exit")
                close()
            else if (action === "back" || action === "accept")
                dialog = ""
            return
        }

        if (profilePicker.opened) {
            profilePicker.handleAction(action)
            return
        }

        switch (action) {
        case "play": dialog = "play"; break
        case "settings": dialog = "settings"; break
        case "instance": dialog = "instance"; break
        case "back":
            if (section !== "instances")
                section = "instances"
            else
                dialog = "exit"
            break
        case "accept":
            if (section === "instances")
                dialog = "play"
            else if (section === "servers")
                dialog = "server"
            else
                dialog = "screenshot"
            break
        case "left":
        case "right":
            if (section === "instances")
                selectInstance(Math.max(0, Math.min(artwork.length - 1, selectedInstance + (action === "left" ? -1 : 1))))
            else
                section = action === "left" ? "screenshots" : "servers"
            break
        case "up":
        case "down":
            if (section === "instances") {
                if (action === "down")
                    section = selectedInstance < 2 ? "screenshots" : "servers"
                else
                    profilePicker.open()
            } else {
                const index = section === "servers" ? selectedServer : selectedScreenshot
                const last = section === "servers" ? servers.length - 1 : screenshotColors.length - 1
                const next = index + (action === "up" ? -1 : 1)
                if (next < 0)
                    section = "instances"
                else if (next <= last) {
                    if (section === "servers")
                        selectedServer = next
                    else
                        selectedScreenshot = next
                }
            }
            break
        }
    }

    Launcher {
        id: launcher
        onGamepad_action: action => {
            if (window.active)
                window.dispatch(action)
        }
    }

    Timer {
        interval: 16
        repeat: true
        running: true
        onTriggered: launcher.poll_gamepad()
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: window.clock = new Date()
    }

    FontLoader { id: inter; source: "Inter.ttf" }

    component Label: Text {
        color: window.foreground
        font.family: inter.name
    }

    component Shortcut: Item {
        id: shortcut
        property string keyName
        property string caption
        property color keyColor: "#d9e3ef"
        property int keyWidth: 36
        signal triggered()

        width: keyWidth + shortcutLabel.implicitWidth + 12
        height: 36

        Rectangle {
            width: shortcut.keyWidth
            height: parent.height
            radius: 18
            color: shortcut.keyColor

            Label {
                anchors.centerIn: parent
                text: shortcut.keyName
                color: "#0e1926"
                font.pixelSize: shortcut.keyWidth === 36 ? 20 : 16
                font.bold: true
            }
        }

        Label {
            id: shortcutLabel
            x: shortcut.keyWidth + 12
            anchors.verticalCenter: parent.verticalCenter
            text: shortcut.caption
            font.pixelSize: 19
        }

        TapHandler { onTapped: shortcut.triggered() }
    }

    Item {
        id: canvas
        width: 1648
        height: 928
        anchors.centerIn: parent
        scale: Math.min(window.width / width, window.height / height)
        focus: true

        Keys.onPressed: event => {
            const actions = {
                [Qt.Key_Left]: "left", [Qt.Key_Right]: "right",
                [Qt.Key_Up]: "up", [Qt.Key_Down]: "down",
                [Qt.Key_Return]: "accept", [Qt.Key_Enter]: "accept",
                [Qt.Key_Space]: "play", [Qt.Key_Escape]: "back",
                [Qt.Key_Y]: "instance", [Qt.Key_F1]: "settings",
                [Qt.Key_X]: "profileSettings",
                [Qt.Key_F11]: "screen"
            }
            const action = actions[event.key]
            if (action !== undefined) {
                event.accepted = true
                if (!event.isAutoRepeat || ["left", "right", "up", "down"].includes(action))
                    window.dispatch(action)
            }
        }

        Label { x: 36; y: 19; text: "CONSOLIFIED"; font.pixelSize: 46; font.bold: true }
        Label { x: 36; y: 77; text: "Minecraft Launcher"; font.pixelSize: 21; color: "#c6d8ed" }

        MouseArea {
            anchors.fill: parent
            z: 1
            visible: profilePicker.opened
            onClicked: profilePicker.close()
        }

        ProfilePicker {
            id: profilePicker
            x: 1033; y: 19; width: 345
            z: profilePicker.opened ? 2 : 0
            fontFamily: inter.name
            onDismissed: canvas.forceActiveFocus()
        }

        Label {
            x: 1410; y: 19
            text: Qt.formatTime(window.clock, "HH:mm")
            font.pixelSize: 32; font.bold: true
        }
        Label {
            x: 1410; y: 60
            text: window.clock.toLocaleDateString(Qt.locale("ru_RU"), "ddd, d MMM")
            font.pixelSize: 17; color: "#bdd0e2"
        }

        Row {
            x: 28; y: 134
            spacing: 16

            Repeater {
                model: window.artwork

                delegate: Item {
                    id: card
                    required property int index
                    required property string modelData
                    readonly property bool selected: index === window.selectedInstance
                    width: selected ? 640 : 294
                    height: 250

                    Behavior on width { NumberAnimation { duration: 230; easing.type: Easing.InOutCubic } }

                    Rectangle { anchors.fill: parent; radius: 18; color: card.modelData }
                    Rectangle {
                        y: 150; width: parent.width; height: 100
                        color: "#152133"
                        bottomLeftRadius: 18; bottomRightRadius: 18
                    }
                    Rectangle {
                        anchors.fill: parent
                        radius: 18
                        color: "transparent"
                        border.width: 4
                        border.color: window.accent
                        opacity: card.selected ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                    Label {
                        x: 25; y: 174
                        text: launcher.instance_name(card.index)
                        font.bold: true
                        font.pixelSize: card.selected ? 36 : 27
                    }
                    Label {
                        x: 25; y: 214
                        text: launcher.instance_details(card.index)
                        color: "#d6e4f5"; font.pixelSize: 18
                    }
                    TapHandler {
                        onTapped: {
                            window.section = "instances"
                            window.selectInstance(card.index)
                        }
                    }

                    Item {
                        x: card.width - 78; y: 190; width: 50; height: 50
                        visible: card.selected && card.width >= 395
                        Image { anchors.fill: parent; source: "play.svg"; sourceSize.width: 50; sourceSize.height: 50 }
                        Label {
                            anchors.centerIn: parent
                            text: "▶"; color: "#12243a"; font.pixelSize: 21; font.bold: true
                        }
                        TapHandler { onTapped: window.dispatch("play") }
                    }
                }
            }
        }

        Rectangle {
            x: 27; y: 436; width: 952; height: 398
            radius: 20; color: window.panel
            Label { x: 28; y: 17; text: "▣  Скриншоты из инстанса"; font.pixelSize: 25; font.bold: true }

            Rectangle {
                x: 17; y: 66; width: 700; height: 306
                radius: 14
                color: window.screenshotColors[window.selectedScreenshot]
                border.width: window.section === "screenshots" ? 2 : 0
                border.color: window.accent
                Behavior on color { ColorAnimation { duration: 180 } }

                Label {
                    x: 30; y: 249
                    text: "Скриншот из папки screenshots"
                    color: "#dfe8ef"; font.pixelSize: 22
                }
                TapHandler {
                    onTapped: {
                        window.section = "screenshots"
                        window.dispatch("accept")
                    }
                }
            }

            Repeater {
                model: 3
                delegate: Rectangle {
                    required property int index
                    x: 729; y: 66 + index * 102; width: 201; height: 96
                    radius: 12
                    color: window.screenshotColors[index + 1]
                    border.width: window.selectedScreenshot === index + 1 ? 2 : 0
                    border.color: window.accent

                    TapHandler {
                        onTapped: {
                            window.section = "screenshots"
                            window.selectedScreenshot = parent.index + 1
                        }
                    }
                }
            }
        }

        Rectangle {
            x: 1001; y: 436; width: 622; height: 398
            radius: 20; color: window.panel
            Label { x: 24; y: 17; text: "⌘  Сервера инстанса"; color: window.section === "servers" ? window.accent : window.foreground; font.pixelSize: 25; font.bold: true }

            Repeater {
                model: window.servers
                delegate: Rectangle {
                    id: server
                    required property int index
                    required property var modelData
                    readonly property bool selected: window.selectedServer === index
                    x: 17; y: 70 + index * 81; width: 588; height: 76
                    radius: 12
                    color: selected ? "#2a4059" : "#223146"
                    border.width: selected ? 2 : 0
                    border.color: window.accent
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Rectangle { x: 16; y: 15; width: 46; height: 46; radius: 8; color: server.modelData.icon }
                    Label { x: 77; y: 9; text: server.modelData.title; font.pixelSize: 21; font.bold: true }
                    Label { x: 77; y: 41; text: server.modelData.address; font.pixelSize: 16; color: "#bacada" }
                    Label { x: 428; y: 30; text: server.modelData.players; font.pixelSize: 17; color: "#9ad6a2" }
                    Rectangle { x: 507; y: 40; width: 17; height: 8; color: "#9ad6a2" }

                    TapHandler {
                        onTapped: {
                            if (window.section === "servers" && server.selected)
                                window.dispatch("accept")
                            else {
                                window.section = "servers"
                                window.selectedServer = server.index
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            y: 854; width: parent.width; height: 74
            z: profilePicker.opened ? 2 : 0
            color: "#0b1727"

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 36
                anchors.verticalCenter: parent.verticalCenter
                visible: !profilePicker.opened
                spacing: 40

                Shortcut {
                    keyWidth: 84
                    keyName: "START"
                    caption: "Играть"
                    onTriggered: window.dispatch("play")
                }
                Shortcut {
                    keyName: "Y"
                    keyColor: "#f4bf37"
                    caption: "Настройки инстанса"
                    onTriggered: window.dispatch("instance")
                }
                Shortcut {
                    keyWidth: 84
                    keyName: "MENU"
                    caption: "Настройки лаунчера"
                    onTriggered: window.dispatch("settings")
                }
            }

            Shortcut {
                anchors.left: parent.left
                anchors.leftMargin: 36
                anchors.verticalCenter: parent.verticalCenter
                visible: profilePicker.canOpenSettings
                keyName: "X"
                keyColor: "#8ccbff"
                caption: "Настройки профиля"
                onTriggered: window.dispatch("profileSettings")
            }

            Shortcut {
                anchors.right: parent.right
                anchors.rightMargin: 36
                anchors.verticalCenter: parent.verticalCenter
                keyName: "B"
                keyColor: "#e95665"
                caption: "Назад"
                onTriggered: window.dispatch("back")
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: opacity > 0
            opacity: window.dialog === "" ? 0 : 1
            color: "#ba08101c"
            Behavior on opacity { NumberAnimation { duration: 140 } }
            MouseArea { anchors.fill: parent; onClicked: window.dispatch("back") }

            Rectangle {
                anchors.centerIn: parent
                width: 560; height: 248; radius: 20
                color: window.panel; border.color: window.accent; border.width: 2
                MouseArea { anchors.fill: parent }

                Label {
                    x: 28; y: 26
                    font.pixelSize: 30; font.bold: true
                    text: ({
                        play: "Запуск Minecraft", instance: "Настройки инстанса",
                        settings: "Настройки лаунчера",
                        server: window.servers[window.selectedServer].title,
                        screenshot: "Скриншоты", exit: "Закрыть лаунчер?"
                    })[window.dialog] ?? ""
                }

                Label {
                    x: 28; y: 84; width: 504
                    wrapMode: Text.WordWrap
                    color: "#c6d8ed"; font.pixelSize: 20
                    text: ({
                        play: launcher.instance_name(window.selectedInstance) + " · Запуск игры пока не подключён.",
                        instance: launcher.instance_details(window.selectedInstance),
                        settings: "Enter, F11 или A переключают полноэкранный режим.",
                        server: window.servers[window.selectedServer].address,
                        screenshot: "Здесь появятся изображения из папки screenshots.",
                        exit: ""
                    })[window.dialog] ?? ""
                }

                Shortcut {
                    x: 28; y: 176; keyName: "B"; keyColor: "#e95665"; caption: "Назад"
                    onTriggered: window.dispatch("back")
                }

                Label {
                    x: 200; y: 182; font.pixelSize: 20; color: window.accent
                    visible: window.dialog === "settings" || window.dialog === "exit"
                    text: window.dialog === "exit" ? "Закрыть" : "Полноэкранный режим"
                    TapHandler {
                        onTapped: {
                            if (window.dialog === "exit")
                                window.close()
                            else
                                window.dispatch("screen")
                        }
                    }
                }
            }
        }
    }
}
