import QtQuick
import QtCore

Item {
    id: picker

    required property string fontFamily
    implicitHeight: card.height + (opened ? popup.height + 8 : 0)
    property string page: ""
    readonly property bool opened: page !== ""
    readonly property bool canOpenSettings: page === "profiles" && optionIndex < profileNames.length
    readonly property string profileName: settings.selectedName
    readonly property var profileNames: ["ItzTomber"].concat(JSON.parse(settings.offlineProfiles))

    property int optionIndex: 0
    property string nameError: ""
    property int settingsIndex: 0
    readonly property bool editingName: page === "offline" || (page === "settings" && settingsIndex > 0)

    signal dismissed()

    function open() {
        page = "profiles"
        optionIndex = Math.max(0, profileNames.indexOf(profileName))
    }

    function close() {
        page = ""
        dismissed()
    }

    function back() {
        switch (page) {
        case "offline":
        case "microsoft":
            page = "add"
            optionIndex = 0
            dismissed()
            break
        case "settings":
            page = "profiles"
            optionIndex = settingsIndex
            profiles.positionViewAtIndex(optionIndex, ListView.Contain)
            dismissed()
            break
        case "add":
            page = "profiles"
            optionIndex = profileNames.length
            break
        default:
            close()
            break
        }
    }

    function selectProfile(index) {
        if (index === profileNames.length) {
            page = "add"
            optionIndex = 0
        } else {
            settings.selectedName = profileNames[index]
            settings.sync()
            close()
        }
    }

    function startNameEdit(name) {
        nameError = ""
        nickname.text = name
        Qt.callLater(() => {
            if (editingName)
                nickname.forceActiveFocus()
        })
    }

    function chooseAccountType(index) {
        page = index === 0 ? "microsoft" : "offline"
        if (page === "offline")
            startNameEdit("")
    }

    function openProfileSettings(index) {
        if (index >= profileNames.length)
            return
        settingsIndex = index
        page = "settings"
        if (editingName)
            startNameEdit(profileNames[index])
    }

    function saveOfflineName() {
        const name = nickname.text.trim()
        const previousIndex = page === "settings" ? settingsIndex : -1
        if (!/^[a-z0-9_]{3,16}$/i.test(name)) {
            nameError = "Используйте 3–16 латинских букв, цифр или знаков _."
            return
        }
        if (profileNames.some((existing, index) => index !== previousIndex && existing.toLowerCase() === name.toLowerCase())) {
            nameError = "Профиль с таким ником уже существует."
            return
        }

        const offline = JSON.parse(settings.offlineProfiles)
        if (previousIndex > 0) {
            offline[previousIndex - 1] = name
            if (profileName === profileNames[previousIndex])
                settings.selectedName = name
        } else {
            offline.push(name)
            settings.selectedName = name
        }
        settings.offlineProfiles = JSON.stringify(offline)
        settings.sync()

        if (page === "settings")
            back()
        else
            close()
    }

    function handleAction(action) {
        if (action === "back") {
            back()
        } else if (action === "profileSettings" && canOpenSettings) {
            openProfileSettings(optionIndex)
        } else if (action === "accept") {
            switch (page) {
            case "profiles": selectProfile(optionIndex); break
            case "add": chooseAccountType(optionIndex); break
            case "offline": saveOfflineName(); break
            case "settings":
                if (editingName)
                    saveOfflineName()
                else
                    back()
                break
            case "microsoft": back(); break
            }
        } else if ((action === "up" || action === "down") && (page === "profiles" || page === "add")) {
            const last = page === "profiles" ? profileNames.length : 1
            optionIndex = Math.max(0, Math.min(last, optionIndex + (action === "up" ? -1 : 1)))
            if (page === "profiles" && optionIndex < profileNames.length)
                profiles.positionViewAtIndex(optionIndex, ListView.Contain)
        }
    }

    Settings {
        id: settings
        category: "Profiles"
        property string offlineProfiles: "[]"
        property string selectedName: "ItzTomber"
    }

    component MenuText: Text {
        color: "#f5f7fc"
        font.family: picker.fontFamily
        font.pixelSize: 18
    }

    component MenuButton: Rectangle {
        id: button
        property alias text: caption.text
        property bool highlighted: false
        property bool primary: false
        signal clicked()
        signal pointerEntered()

        implicitHeight: 44
        radius: 8
        color: mouse.pressed ? "#34506e" : mouse.containsMouse || highlighted ? "#2a4059" : "#1b283b"
        border.width: highlighted ? 1 : 0
        border.color: "#8ccbff"
        Accessible.role: Accessible.Button
        Accessible.name: text
        Accessible.onPressAction: clicked()

        MenuText {
            id: caption
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            color: button.primary ? "#8ccbff" : "#f5f7fc"
            elide: Text.ElideRight
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
            onEntered: button.pointerEntered()
        }
    }

    Rectangle {
        id: card
        width: parent.width
        height: 74
        radius: 18
        color: toggle.pressed ? "#34506e" : toggle.containsMouse || picker.opened ? "#2a4059" : "#1b283b"
        Behavior on color { ColorAnimation { duration: 120 } }

        Accessible.role: Accessible.Button
        Accessible.name: picker.profileName
        Accessible.onPressAction: picker.opened ? picker.close() : picker.open()

        ProfileAvatar {
            x: 14; width: 52; height: 52
            anchors.verticalCenter: parent.verticalCenter
            profileName: picker.profileName
        }

        MenuText {
            x: 82
            width: parent.width - x - 48
            anchors.verticalCenter: parent.verticalCenter
            text: picker.profileName
            font.pixelSize: 29
            font.bold: true
            elide: Text.ElideRight
        }

        MenuText {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: picker.opened ? "⌃" : "⌄"
            color: "#bdd0e2"
        }

        MouseArea {
            id: toggle
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: picker.opened ? picker.close() : picker.open()
        }
    }

    Rectangle {
        id: popup
        y: card.height + 8
        width: picker.width
        height: content.implicitHeight + 24
        visible: picker.opened
        radius: 14
        color: "#152133"
        border.width: 1
        border.color: "#435d82"

        MouseArea { anchors.fill: parent }

        Column {
            id: content
            x: 12; y: 12
            width: parent.width - 24
            spacing: 8

            MenuText {
                x: 4
                font.bold: true
                text: ({
                    profiles: "Профили",
                    add: "Добавить профиль",
                    offline: "Автономная учётная запись",
                    microsoft: "Вход через Microsoft",
                    settings: "Настройки профиля"
                })[picker.page] ?? ""
            }

            ListView {
                id: profiles
                visible: picker.page === "profiles"
                width: parent.width
                height: Math.min(count, 5) * 44
                clip: true
                model: picker.profileNames

                delegate: MenuButton {
                    required property int index
                    required property string modelData
                    width: ListView.view.width
                    text: modelData === picker.profileName ? "✓  " + modelData : modelData
                    highlighted: index === picker.optionIndex
                    onClicked: picker.selectProfile(index)
                    onPointerEntered: picker.optionIndex = index
                }
            }

            MenuButton {
                width: parent.width
                visible: picker.page === "profiles"
                text: "+  Добавить новый профиль"
                primary: true
                highlighted: picker.optionIndex === picker.profileNames.length
                onClicked: picker.selectProfile(picker.profileNames.length)
                onPointerEntered: picker.optionIndex = picker.profileNames.length
            }

            MenuButton {
                width: parent.width
                visible: picker.page === "add"
                text: "Авторизация через Microsoft"
                highlighted: picker.optionIndex === 0
                onClicked: picker.chooseAccountType(0)
            }

            MenuButton {
                width: parent.width
                visible: picker.page === "add"
                text: "Автономная учётная запись"
                highlighted: picker.optionIndex === 1
                onClicked: picker.chooseAccountType(1)
            }

            MenuText {
                x: 4
                width: parent.width - 4
                visible: picker.page === "settings" && !picker.editingName
                text: picker.profileNames[picker.settingsIndex] ?? ""
                elide: Text.ElideRight
            }

            Rectangle {
                width: parent.width
                height: 46
                visible: picker.editingName
                radius: 8
                color: "#0b1727"
                border.color: nickname.activeFocus ? "#8ccbff" : "#435d82"
                border.width: 1

                MenuText {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Ник Minecraft"
                    color: "#bdd0e2"
                    visible: nickname.text.length === 0
                }

                TextInput {
                    id: nickname
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: picker.fontFamily
                    font.pixelSize: 18
                    color: "#f5f7fc"
                    maximumLength: 16
                    selectByMouse: true
                    Accessible.name: "Ник Minecraft"
                    onTextEdited: picker.nameError = ""
                    onAccepted: picker.saveOfflineName()
                }
            }

            MenuText {
                width: parent.width
                visible: picker.page === "microsoft" || (picker.editingName && picker.nameError !== "")
                wrapMode: Text.WordWrap
                color: picker.editingName ? "#ff9ba7" : "#bdd0e2"
                text: picker.editingName ? picker.nameError : "Для входа нужен настроенный доступ приложения к Minecraft Services."
            }

            MenuButton {
                width: parent.width
                visible: picker.editingName
                text: picker.page === "settings" ? "Сохранить ник" : "Создать профиль"
                primary: true
                onClicked: picker.saveOfflineName()
            }

            MenuButton {
                width: parent.width
                visible: picker.page !== "profiles"
                text: "‹ Назад"
                onClicked: picker.back()
            }
        }
    }
}
