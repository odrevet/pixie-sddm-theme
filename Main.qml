import QtQuick 2.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#282828"

    property string selectedName: ""
    property int currentSession: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool failed: false
    property bool powerOpen: false

    readonly property color blue: "#1c6bd0"
    readonly property color card: "#3d3d3d"
    readonly property color fg: "#ffffff"
    readonly property color fgDim: "#9a9a9a"
    readonly property string fontName: "Cantarell"

    function doLogin() {
        if (selectedName === "")
            return
        sddm.login(selectedName, password.text, currentSession)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.failed = true
            password.text = ""
            password.forceActiveFocus()
        }
    }

    // Close the power menu when clicking anywhere else
    MouseArea {
        anchors.fill: parent
        enabled: root.powerOpen
        onClicked: root.powerOpen = false
    }

    // Date and time, centered at the top
    Text {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: 20
        color: root.fg
        font.family: root.fontName
        font.pixelSize: 20
        font.bold: true
        text: Qt.formatDateTime(new Date(), "MMM d  HH:mm")
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: clock.text = Qt.formatDateTime(new Date(), "MMM d  HH:mm")
    }

    // Top right: session selector (click to cycle) and power button
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 28
        y: 18
        spacing: 22

        // Only shown when more than one session is available
        Item {
            width: sessionLabel.width
            height: 28
            visible: sessionModel.count > 1
            Repeater {
                model: sessionModel
                Text {
                    id: sessionLabel
                    visible: index === root.currentSession
                    text: model.name
                    color: root.fg
                    font.family: root.fontName
                    font.pixelSize: 16
                    anchors.verticalCenter: parent.verticalCenter
                    onWidthChanged: if (visible) parent.width = width
                    onVisibleChanged: if (visible) parent.width = width
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.currentSession = (root.currentSession + 1) % sessionModel.count
            }
        }

        // Power icon drawn by hand, no icon theme needed
        Item {
            width: 28
            height: 28
            Canvas {
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.strokeStyle = "#ffffff"
                    ctx.lineWidth = 2.5
                    ctx.lineCap = "round"
                    ctx.beginPath()
                    ctx.arc(14, 15, 8, -Math.PI / 2 + 0.6, -Math.PI / 2 - 0.6 + 2 * Math.PI)
                    ctx.stroke()
                    ctx.beginPath()
                    ctx.moveTo(14, 4)
                    ctx.lineTo(14, 14)
                    ctx.stroke()
                }
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.powerOpen = !root.powerOpen
            }
        }
    }

    // Power menu (suspend, restart, power off)
    Rectangle {
        visible: root.powerOpen
        z: 10
        anchors.right: parent.right
        anchors.rightMargin: 20
        y: 54
        width: 180
        height: powerCol.height + 16
        radius: 10
        color: "#3d3d3d"

        Column {
            id: powerCol
            anchors.centerIn: parent
            width: parent.width - 16
            Repeater {
                model: [
                    { label: "Suspend", act: 0, ok: sddm.canSuspend },
                    { label: "Restart", act: 1, ok: sddm.canReboot },
                    { label: "Power Off", act: 2, ok: sddm.canPowerOff }
                ]
                Rectangle {
                    // Hide actions the system does not allow
                    visible: modelData.ok
                    width: powerCol.width
                    height: modelData.ok ? 36 : 0
                    radius: 6
                    color: itemMouse.containsMouse ? "#4d4d4d" : "transparent"
                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: root.fg
                        font.family: root.fontName
                        font.pixelSize: 15
                    }
                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            root.powerOpen = false
                            if (modelData.act === 0) sddm.suspend()
                            else if (modelData.act === 1) sddm.reboot()
                            else sddm.powerOff()
                        }
                    }
                }
            }
        }
    }

    // Center: user list, password field and error message
    Column {
        anchors.centerIn: parent
        spacing: 16

        // All users are listed (no "Not listed?" entry)
        ListView {
            id: list
            width: 440
            height: Math.min(count, 4) * 110 - 10
            clip: true
            interactive: count > 4
            spacing: 10
            model: userModel
            currentIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0

            delegate: Rectangle {
                width: 440
                height: 100
                radius: 12
                color: ListView.isCurrentItem ? root.blue : root.card

                // Remember the login name of the initially selected user
                Component.onCompleted: {
                    if (index === list.currentIndex)
                        root.selectedName = model.name
                }

                // Round avatar: user picture if available, default silhouette otherwise
                Canvas {
                    id: avatar
                    x: 8
                    y: 8
                    width: 84
                    height: 84
                    // SDDM may give a plain path or a file URL
                    property string src: !model.icon ? "" : (String(model.icon).charAt(0) === "/" ? "file://" + model.icon : String(model.icon))
                    Component.onCompleted: if (src !== "") loadImage(src)
                    onImageLoaded: requestPaint()
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.save()
                        ctx.beginPath()
                        ctx.arc(42, 42, 42, 0, 2 * Math.PI)
                        ctx.clip()
                        if (src !== "" && isImageLoaded(src)) {
                            ctx.drawImage(src, 0, 0, width, height)
                        } else {
                            // Default avatar: translucent disc with head and shoulders
                            ctx.fillStyle = "rgba(255,255,255,0.08)"
                            ctx.fillRect(0, 0, width, height)
                            ctx.fillStyle = "rgba(255,255,255,0.85)"
                            ctx.beginPath()
                            ctx.arc(42, 34, 11, 0, 2 * Math.PI)
                            ctx.fill()
                            ctx.beginPath()
                            ctx.moveTo(24, 64)
                            ctx.bezierCurveTo(24, 42, 60, 42, 60, 64)
                            ctx.closePath()
                            ctx.fill()
                        }
                        ctx.restore()
                    }
                }

                // Display name, falls back to the login name
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 108
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: model.realName !== "" ? model.realName : model.name
                    color: root.fg
                    font.family: root.fontName
                    font.pixelSize: 24
                    font.bold: true
                }

                // Select this user and focus the password field
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        list.currentIndex = index
                        root.selectedName = model.name
                        root.failed = false
                        password.text = ""
                        password.forceActiveFocus()
                    }
                }
            }
        }

        // Password field
        Rectangle {
            width: 440
            height: 52
            radius: 10
            color: root.card
            border.width: 2
            border.color: password.activeFocus ? root.blue : "transparent"

            // Placeholder shown while the field is empty
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                visible: password.text === ""
                text: "Password"
                color: root.fgDim
                font.family: root.fontName
                font.pixelSize: 18
            }

            TextInput {
                id: password
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                passwordCharacter: "\u2022"
                color: root.fg
                font.family: root.fontName
                font.pixelSize: 18
                focus: true
                clip: true
                onAccepted: root.doLogin()
                Keys.onEscapePressed: text = ""
                onTextChanged: root.failed = false
            }
        }

        // Error message after a failed login
        Text {
            width: 440
            horizontalAlignment: Text.AlignHCenter
            visible: root.failed
            text: "Sorry, that didn't work. Please try again."
            color: "#ff7b63"
            font.family: root.fontName
            font.pixelSize: 15
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
