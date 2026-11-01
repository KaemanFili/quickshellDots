import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import QtQuick
import "AudioSourceLabels.js" as Labels

Item {
    id: root
    property PwNode sink

    readonly property var sources: links.linkGroups
        .filter(group => group.target === root.sink && group.source?.isStream)
        .map(group => group.source)

    readonly property string summary: {
        const activeSources = links.linkGroups
            .filter(group => group.target === root.sink && group.state === PwLinkState.Active
                && group.source?.isStream && group.source?.ready
                && !group.source.audio?.muted && group.source.audio?.volume > 0)
            .map(group => ({
                name: group.source.name,
                description: group.source.description,
                properties: group.source.properties
            }))
        const players = Mpris.players.values.map(player => ({
            identity: player.identity,
            desktopEntry: player.desktopEntry,
            dbusName: player.dbusName,
            isPlaying: player.isPlaying,
            trackTitle: player.trackTitle,
            trackArtist: player.trackArtist
        }))
        return Labels.describe(activeSources, players)
    }

    PwNodeLinkTracker {
        id: links
        node: root.sink
    }

    PwObjectTracker {
        // Link-group states stay unknown until the connections themselves are bound.
        objects: root.sink ? [root.sink].concat(root.sources,
            links.linkGroups.map(group => group)) : []
    }
}
