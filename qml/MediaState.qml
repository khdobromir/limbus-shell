pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Mpris

QtObject {
    id: media

    readonly property list<MprisPlayer> players: Mpris.players.values.slice()
        .sort((left, right) => left.dbusName.localeCompare(right.dbusName))
    readonly property list<MprisPlayer> playing: players.filter(player => player.isPlaying)
    readonly property MprisPlayer player: players.includes(pinnedPlayer) ? pinnedPlayer : automaticPlayer

    property MprisPlayer pinnedPlayer
    property MprisPlayer automaticPlayer

    onPlayersChanged: Qt.callLater(reconcile)
    onPlayingChanged: Qt.callLater(reconcile)
    Component.onCompleted: reconcile()

    function reconcile(): void {
        if (pinnedPlayer && !players.includes(pinnedPlayer))
            pinnedPlayer = null;
        if (playing.includes(automaticPlayer))
            return;
        automaticPlayer = playing[0] ?? (players.includes(automaticPlayer) ? automaticPlayer : players[0] ?? null);
    }

    function select(target: MprisPlayer): void {
        if (!target || players.includes(target))
            pinnedPlayer = target;
    }
}
