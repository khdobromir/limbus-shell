pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Quickshell.Services.Mpris

Flickable {
    id: center

    required property VisualStyle visualStyle
    required property MediaState media
    required property SystemState system
    required property bool expanded

    signal dismissed()

    readonly property MprisPlayer player: media.player
    readonly property bool hasPosition: player?.positionSupported ?? false
    readonly property real duration: player?.lengthSupported && Number.isFinite(player.length) ? player.length : 0
    readonly property bool seekable: hasPosition && duration > 0 && (player?.canSeek ?? false)
    readonly property url artwork: {
        const supplied = player?.trackArtUrl.toString() ?? "";
        return /^(https?:\/\/|file:\/\/\/)/i.test(supplied) ? supplied : "";
    }

    property real position: 0

    contentWidth: width
    contentHeight: body.height
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    enabled: expanded

    Basic.ScrollBar.vertical: Basic.ScrollBar {
        policy: center.contentHeight > center.height ? Basic.ScrollBar.AlwaysOn : Basic.ScrollBar.AlwaysOff
    }

    function updatePosition(): void {
        position = hasPosition ? Math.max(0, player.position) : 0;
    }

    function timestamp(seconds: real): string {
        const whole = Math.max(0, Math.floor(seconds));
        const minutes = Math.floor(whole / 60);
        return qsTr("%1:%2").arg(minutes).arg(String(whole % 60).padStart(2, "0"));
    }

    onPlayerChanged: updatePosition()
    onHasPositionChanged: updatePosition()

    Connections {
        target: center.player
        function onPositionChanged(): void { center.updatePosition(); }
        function onPlaybackStateChanged(): void { center.updatePosition(); }
        function onPostTrackChanged(): void { center.updatePosition(); }
    }

    Timer {
        interval: 1000
        repeat: true
        running: center.expanded && center.hasPosition && (center.player?.isPlaying ?? false)
        onTriggered: center.updatePosition()
    }

    component PlaybackButton: FrameButton {
        id: action

        signal requested(MprisPlayer target)

        property MprisPlayer pressedPlayer
        property int pressedTrack: -1

        visualStyle: center.visualStyle
        onPressed: {
            pressedPlayer = center.player;
            pressedTrack = pressedPlayer?.uniqueId ?? -1;
        }
        onClicked: {
            if (pressedPlayer && pressedPlayer === center.player && pressedTrack === pressedPlayer.uniqueId)
                requested(pressedPlayer);
        }
    }

    Column {
        id: body

        x: center.visualStyle.spacing
        width: Math.max(0, center.width - 2 * x)
        topPadding: center.visualStyle.spacing
        bottomPadding: topPadding
        spacing: 5

        RowLayout {
            width: body.width
            spacing: center.visualStyle.spacing

            Item {
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                visible: center.player !== null && body.width >= 194

                Rectangle {
                    anchors.fill: parent
                    radius: center.visualStyle.componentRadius
                    color: center.visualStyle.surface
                }

                Image {
                    id: cover

                    anchors.fill: parent
                    source: center.expanded ? center.artwork : ""
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                    sourceSize.width: 96
                    sourceSize.height: 96
                }

                Text {
                    anchors.centerIn: parent
                    visible: cover.status !== Image.Ready
                    text: "♪"
                    color: center.visualStyle.muted
                    font.pixelSize: 24
                    Accessible.ignored: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: center.player ? center.player.trackTitle || qsTr("Unknown track") : qsTr("No media players")
                    textFormat: Text.PlainText
                    font: center.visualStyle.headingFont
                    color: center.visualStyle.foreground
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: center.player !== null
                    text: [center.player?.trackArtist, center.player?.trackAlbum].filter(part => part).join(" · ")
                    textFormat: Text.PlainText
                    color: center.visualStyle.muted
                    font: center.visualStyle.textFont
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    visible: center.player !== null
                    text: center.player ? qsTr("%1 · %2").arg(center.player.identity || center.player.dbusName)
                        .arg(MprisPlaybackState.toString(center.player.playbackState)) : ""
                    textFormat: Text.PlainText
                    color: center.visualStyle.muted
                    font: center.visualStyle.textFont
                    elide: Text.ElideRight
                }
            }

            FrameButton {
                visualStyle: center.visualStyle
                compact: true
                Layout.preferredWidth: 28
                glyph: "close"
                description: qsTr("Close media center")
                onClicked: center.dismissed()
            }
        }

        Flow {
            width: body.width
            spacing: 4
            visible: center.player !== null

            PlaybackButton {
                visible: center.player?.canGoPrevious ?? false
                glyph: "previous"
                description: qsTr("Previous")
                onRequested: target => {
                    if (target.canGoPrevious)
                        target.previous();
                }
            }
            PlaybackButton {
                id: playPause

                property bool wasPlaying: false

                visible: center.player?.isPlaying ? center.player.canPause : center.player?.canPlay ?? false
                glyph: center.player?.isPlaying ? "pause" : "play"
                description: center.player?.isPlaying ? qsTr("Pause") : qsTr("Play")
                onPressed: wasPlaying = center.player?.isPlaying ?? false
                onRequested: target => {
                    if (wasPlaying !== target.isPlaying)
                        return;
                    if (wasPlaying && target.canPause)
                        target.pause();
                    else if (!wasPlaying && target.canPlay)
                        target.play();
                }
            }
            PlaybackButton {
                visible: center.player?.canGoNext ?? false
                glyph: "next"
                description: qsTr("Next")
                onRequested: target => {
                    if (target.canGoNext)
                        target.next();
                }
            }
        }

        RowLayout {
            width: body.width
            visible: center.player !== null && (center.hasPosition || center.duration > 0)

            Basic.Slider {
                id: seek

                property MprisPlayer gesturePlayer
                property int gestureTrack: -1
                property real requestedPosition: -1

                Layout.fillWidth: true
                visible: center.seekable
                enabled: center.seekable && center.expanded
                from: 0
                to: center.duration
                Binding on value {
                    when: !seek.pressed
                    value: Math.min(seek.to, center.position)
                    restoreMode: Binding.RestoreNone
                }
                palette.mid: center.visualStyle.border
                palette.highlight: center.visualStyle.accent
                Accessible.name: qsTr("Playback position")

                onPressedChanged: {
                    if (pressed) {
                        gesturePlayer = center.player;
                        gestureTrack = gesturePlayer?.uniqueId ?? -1;
                        requestedPosition = -1;
                    } else {
                        const target = gesturePlayer;
                        if (requestedPosition >= 0 && target && target === center.player
                            && gestureTrack === target.uniqueId && center.seekable)
                            target.seek(Math.min(requestedPosition, center.duration) - target.position);
                        gesturePlayer = null;
                        center.updatePosition();
                    }
                }

                onMoved: {
                    if (pressed)
                        requestedPosition = value;
                }
            }

            Text {
                Layout.preferredWidth: implicitWidth
                text: [center.hasPosition ? center.timestamp(seek.pressed ? seek.value : center.position) : "",
                    center.duration > 0 ? center.timestamp(center.duration) : ""].filter(part => part).join(" / ")
                font: center.visualStyle.textFont
                color: center.visualStyle.muted
            }
        }

        Flow {
            width: body.width
            spacing: 4

            PlaybackButton {
                visible: (center.player?.canControl ?? false) && center.player.shuffleSupported
                text: center.player?.shuffle ? qsTr("Shuffle on") : qsTr("Shuffle off")
                checked: center.player?.shuffle ?? false
                onRequested: target => {
                    if (target.canControl && target.shuffleSupported)
                        target.shuffle = !target.shuffle;
                }
            }

            PlaybackButton {
                visible: (center.player?.canControl ?? false) && center.player.loopSupported
                text: qsTr("Repeat · %1").arg(center.player ? MprisLoopState.toString(center.player.loopState) : "")
                checked: (center.player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None
                onRequested: target => {
                    if (target.canControl && target.loopSupported)
                        target.loopState = (target.loopState + 1) % 3;
                }
            }
        }

        Flow {
            width: body.width
            spacing: 4
            visible: center.media.players.length > 1 || center.media.pinnedPlayer !== null

            FrameButton {
                visualStyle: center.visualStyle
                text: qsTr("Auto")
                checked: center.media.pinnedPlayer === null
                onClicked: center.media.select(null)
            }

            Repeater {
                model: center.media.players
                FrameButton {
                    required property MprisPlayer modelData

                    width: Math.min(body.width, implicitWidth)
                    visualStyle: center.visualStyle
                    text: modelData.identity || modelData.dbusName
                    checked: center.player === modelData
                    onClicked: center.media.select(modelData)
                }
            }
        }

        VolumeControl {
            width: body.width
            visualStyle: center.visualStyle
            node: center.system.sink
            label: qsTr("Output volume")
        }
    }
}
