import QtQuick

Item {
    id: avatar

    required property string profileName
    required property string profileId

    property url nameMcFace
    property url mojangSkin

    function request(url, onSuccess) {
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState === XMLHttpRequest.DONE && xhr.status === 200)
                onSuccess(xhr.responseText)
        }
        xhr.open("GET", url)
        xhr.send()
    }

    Component.onCompleted: {
        request("https://namemc.com/profile/" + encodeURIComponent(profileName), html => {
            // The profile's body render identifies the current skin by its NameMC hash.
            const preview = html.match(/https:\/\/render\.namemc\.com\/skin\/3d\/body\.png\?[^"'<>\s]*?\bskin=([0-9a-f]{16})(?![0-9a-f])/i)
            if (preview)
                nameMcFace = "https://render.namemc.com/skin/2d/face.png?skin=" + preview[1] + "&overlay&scale=8"
        })

        request("https://sessionserver.mojang.com/session/minecraft/profile/" + encodeURIComponent(profileId), json => {
            try {
                const profile = JSON.parse(json)
                const property = profile.properties.find(entry => entry.name === "textures")
                if (!property)
                    return
                const texture = JSON.parse(Qt.atob(property.value)).textures.SKIN?.url
                const hash = /^https?:\/\/textures\.minecraft\.net\/texture\/([0-9a-f]+)$/i.exec(texture)
                if (hash)
                    mojangSkin = "https://textures.minecraft.net/texture/" + hash[1]
            } catch (error) {
                console.warn("Could not read Minecraft skin metadata:", error)
            }
        })
    }

    Rectangle {
        anchors.fill: parent
        color: "#35445c"
    }

    Text {
        anchors.centerIn: parent
        visible: nameMc.status !== Image.Ready && face.status !== Image.Ready
        text: avatar.profileName.charAt(0).toUpperCase()
        font.pixelSize: 24
        font.bold: true
        color: "#d6e4f5"
    }

    Image {
        id: face
        anchors.fill: parent
        smooth: false
        source: avatar.mojangSkin
        sourceClipRect: Qt.rect(8, 8, 8, 8)
        visible: status === Image.Ready && nameMc.status !== Image.Ready
    }

    Image {
        anchors.fill: parent
        smooth: false
        source: avatar.mojangSkin
        sourceClipRect: Qt.rect(40, 8, 8, 8)
        visible: face.visible && status === Image.Ready
    }

    Image {
        id: nameMc
        anchors.fill: parent
        smooth: false
        source: avatar.nameMcFace
        visible: status === Image.Ready
    }
}
