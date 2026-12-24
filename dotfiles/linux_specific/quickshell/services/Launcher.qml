import Quickshell
import QtQuick

// Application search / fuzzy scoring / launching.
Item {
    id: root

    property string query: ""

    function reset() {
        root.query = "";
    }

    // Closest fuzzy match for the current query, or null
    readonly property var bestMatch: {
        const q = root.query.trim().toLowerCase();
        if (!q) return null;
        let best = null;
        let bestScore = -Infinity;
        const apps = DesktopEntries.applications.values;
        for (let i = 0; i < apps.length; i++) {
            const entry = apps[i];
            const score = root.fuzzyScore(q, entry);
            if (score === null) continue;
            const name = (entry.name || "").toLowerCase();
            if (score > bestScore
                    || (score === bestScore && best !== null
                        && name < (best.name || "").toLowerCase())) {
                best = entry;
                bestScore = score;
            }
        }
        return best;
    }

    // Remaining suffix of the best match when it starts with the query.
    readonly property string completionSuffix: {
        const q = root.query;
        if (!q || !root.bestMatch) return "";
        const name = root.bestMatch.name || "";
        if (name.toLowerCase().startsWith(q.toLowerCase()))
            return name.substring(q.length);
        return "";
    }

    function fuzzyScore(q, entry) {
        let best = root.scoreText(q, entry.name || "");
        const generic = root.scoreText(q, entry.genericName || "");
        if (generic !== null)
            best = best === null ? generic - 50 : Math.max(best, generic - 50);
        const keywords = (entry.keywords || []).join(" ");
        const kw = root.scoreText(q, keywords);
        if (kw !== null)
            best = best === null ? kw - 80 : Math.max(best, kw - 80);
        return best;
    }

    // Subsequence fuzzy score; null when q is not a subsequence of text.
    // Prefix hits win big, then word-boundary and consecutive bonuses.
    function scoreText(q, text) {
        const t = (text || "").toLowerCase();
        if (!t) return null;
        if (t.startsWith(q)) return 1000 - t.length;
        let qi = 0;
        let score = 0;
        let lastPos = -2;
        for (let p = 0; p < t.length && qi < q.length; p++) {
            if (t[p] !== q[qi]) continue;
            score += 10;
            if (p === 0 || " -_/.".indexOf(t[p - 1]) !== -1) score += 15;
            if (p === lastPos + 1) score += 10;
            lastPos = p;
            qi++;
        }
        return qi === q.length ? score : null;
    }

    function launchBest() {
        const entry = root.bestMatch;
        if (!entry) return;
        const command = entry.command;
        if (!command || command.length === 0) return;

        const launchCommand = entry.runInTerminal
                              ? ["kitty", "-e"].concat(command)
                              : command;
        const context = { command: launchCommand };
        if (entry.workingDirectory)
            context.workingDirectory = entry.workingDirectory;
        Quickshell.execDetached(context);
    }
}
