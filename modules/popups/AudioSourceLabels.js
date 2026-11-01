.pragma library

function normalize(value) {
    return String(value || "").toLowerCase().replace(/[^a-z0-9]/g, "")
}

function matches(stream, player) {
    const props = stream.properties || {}
    const appNames = [props["application.name"], props["application.process.binary"],
                      props["application.id"]].map(normalize).filter(value => value.length > 2)
    const playerNames = [player.identity, player.desktopEntry,
                         String(player.dbusName || "").replace(/^org\.mpris\.MediaPlayer2\./, "").split(".")[0]]
                         .map(normalize).filter(value => value.length > 2)
    return appNames.some(app => playerNames.some(name => app === name
        || (app.length > 4 && name.length > 4 && (app.includes(name) || name.includes(app)))))
}

function describe(streams, players) {
    const labels = []
    const playing = players.filter(player => player.isPlaying)
    for (const stream of streams) {
        const props = stream.properties || {}
        const binary = normalize(props["application.process.binary"])
        const appId = normalize(props["application.id"])
        const isDiscord = binary === "discord" || appId === "comdiscordappdiscord"
        const app = (isDiscord ? "Discord" : "") || props["application.name"] || props["application.process.binary"]
                    || stream.description || stream.name || "Unknown application"
        const candidates = playing.filter(player => matches(stream, player))
        // Multiple browser sessions may share an app name; don't guess which song is audible.
        const player = candidates.length === 1 ? candidates[0] : null
        const track = player?.trackTitle
            ? player.trackTitle + (player.trackArtist ? " — " + player.trackArtist : "") : ""
        const label = track ? track + " · " + app : app
        if (!labels.includes(label)) labels.push(label)
    }
    return labels.join("\n") || "Current output audio"
}
