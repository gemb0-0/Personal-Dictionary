import QtQuick
import Quickshell
import Quickshell.Io
import qs.Services

QtObject {
    id: root

    property var pluginService: null
    property string pluginId: "personalDictionary"
    property string trigger: ""
    property string actionMode: "copy"
    property bool clipboardEnabled: true

    signal itemsChanged

    // Dictionary entries loaded from plugin state
    property var entries: []

    // Clipboard search state
    property var clipboardResults: []
    property string lastClipboardQuery: ""
    property var activeClipboardProcess: null

    Component.onCompleted: {
        loadSettings();
        loadEntries();
    }

    onPluginServiceChanged: {
        if (pluginService) {
            loadSettings();
            loadEntries();
        }
    }

    // React to settings changes (e.g., trigger updated from Settings UI)
    property var pluginDataChangedConnection: Connections {
        target: pluginService
        enabled: pluginService !== null

        function onPluginDataChanged(changedPluginId) {
            if (changedPluginId === "personalDictionary")
                loadSettings();
        }
    }

    // React to state changes (e.g., entries added/removed from Settings UI)
    property var pluginStateChangedConnection: Connections {
        target: pluginService
        enabled: pluginService !== null

        function onPluginStateChanged(changedPluginId) {
            if (changedPluginId === "personalDictionary") {
                loadEntries();
                itemsChanged();
            }
        }
    }

    function loadSettings() {
        if (!pluginService) return;
        trigger = pluginService.loadPluginData("personalDictionary", "trigger", "");
        actionMode = pluginService.loadPluginData("personalDictionary", "actionMode", "copy");
        clipboardEnabled = pluginService.loadPluginData("personalDictionary", "clipboardEnabled", true);
    }

    function loadEntries() {
        if (!pluginService) return;
        entries = pluginService.loadPluginState("personalDictionary", "entries", []);
    }

    // -------------------------------------------------------------------------
    // Clipboard Search
    // -------------------------------------------------------------------------

    property Component clipboardSearchComponent: Component {
        Process {
            property string searchQuery: ""
            command: ["dms", "cl", "search", searchQuery, "--limit", "10", "--json"]

            property string outputBuffer: ""

            stdout: SplitParser {
                onRead: line => outputBuffer += line
            }

            onExited: (exitCode) => {
                if (exitCode === 0 && outputBuffer) {
                    try {
                        const parsed = JSON.parse(outputBuffer);
                        root.clipboardResults = Array.isArray(parsed.entries) ? parsed.entries : [];
                    } catch (e) {
                        root.clipboardResults = [];
                    }
                } else {
                    root.clipboardResults = [];
                }
                if (pluginService)
                    pluginService.requestLauncherUpdate(pluginId);
                destroy();
            }
        }
    }

    function searchClipboard(query) {
        // Cancel any in-flight search
        if (activeClipboardProcess) {
            activeClipboardProcess.running = false;
            activeClipboardProcess.destroy();
            activeClipboardProcess = null;
        }

        lastClipboardQuery = query;
        var proc = clipboardSearchComponent.createObject(root, { searchQuery: query });
        activeClipboardProcess = proc;
        proc.running = true;
    }

    // -------------------------------------------------------------------------
    // Launcher API
    // -------------------------------------------------------------------------

    function getItems(query) {
        if (!query || query.trim().length === 0) {
            // No query: return all entries so the user can browse
            // Clear any stale clipboard results
            if (clipboardResults.length > 0) {
                clipboardResults = [];
                lastClipboardQuery = "";
            }
            return entries.map(function(entry, index) {
                return {
                    name: entry.shortcut,
                    icon: "material:text_snippet",
                    comment: entry.text,
                    action: "copy:" + entry.text,
                    categories: ["Personal Dictionary"],
                    _preScored: 900 - index
                };
            }).concat([addNewEntryItem()]).slice(0, 50);
        }

        const lowerQuery = query.trim().toLowerCase();
        const results = [];

        for (let i = 0; i < entries.length; i++) {
            const entry = entries[i];
            const shortcutLower = entry.shortcut.toLowerCase();
            const textLower = entry.text.toLowerCase();

            // Match against shortcut (primary) or text content (secondary)
            let score = 0;
            if (shortcutLower === lowerQuery) {
                score = 5000; // Exact shortcut match — highest priority
            } else if (shortcutLower.startsWith(lowerQuery)) {
                score = 3000;
            } else if (shortcutLower.includes(lowerQuery)) {
                score = 2000;
            } else if (textLower.includes(lowerQuery)) {
                score = 1000;
            }

            if (score > 0) {
                results.push({
                    name: entry.shortcut,
                    icon: "material:text_snippet",
                    comment: entry.text,
                    action: "copy:" + entry.text,
                    categories: ["Personal Dictionary"],
                    _preScored: score
                });
            }
        }

        results.sort((a, b) => b._preScored - a._preScored);

        // --- Clipboard search integration ---
        let clipboardQuery = query.trim();

        // Read directly from settings to ensure latest value
        const isClipboardEnabled = pluginService
            ? pluginService.loadPluginData("personalDictionary", "clipboardEnabled", true)
            : clipboardEnabled;

        const shouldSearchClipboard = isClipboardEnabled && clipboardQuery.length > 0;

        if (shouldSearchClipboard && clipboardQuery !== lastClipboardQuery) {
            searchClipboard(clipboardQuery);
        } else if (!shouldSearchClipboard) {
            clipboardResults = [];
            lastClipboardQuery = "";
        }

        // Map cached clipboardResults into launcher items (scored below dictionary)
        const clipboardItems = clipboardResults.map(function(entry, index) {
            const preview = (entry.preview || "").substring(0, 80);
            return {
                name: preview || "(clipboard entry)",
                icon: "material:content_paste",
                comment: new Date(entry.timestamp).toLocaleString(),
                action: "clipget:" + entry.id,
                categories: ["Clipboard"],
                _preScored: 500 - index
            };
        });

        // Add shortcut item always goes last
        return results.concat(clipboardItems).concat([addNewEntryItem()]).slice(0, 50);
    }

    function addNewEntryItem() {
        return {
            name: "Add new shortcut",
            icon: "material:add_circle_outline",
            comment: "Open plugin settings to add a new shortcut",
            action: "settings:open",
            categories: ["Personal Dictionary"],
            _preScored: 1  
        };
    }

    function executeItem(item) {
        if (!item?.action) return;

        const actionParts = item.action.split(":");
        const actionType = actionParts[0];
        const actionData = actionParts.slice(1).join(":");

        if (actionType === "copy") {
            const copyCommand = "if command -v dms >/dev/null 2>&1; then printf '%s' \"$1\" | setsid dms cl copy; else printf '%s' \"$1\" | wl-copy; fi";

            // Copy to clipboard (skip if paste-only mode)
            if (actionMode !== "paste")
                Quickshell.execDetached(["sh", "-c", copyCommand, "copy", actionData]);

            // Type into focused window via wtype (delay lets launcher close first)
            if (actionMode === "paste")
                Quickshell.execDetached(["sh", "-c", "sleep 0.15 && wtype \"$1\"", "paste", actionData]);

            if (actionMode === "copy")
                ToastService?.showInfo("Copied to clipboard", actionData.substring(0, 50));
        } else if (actionType === "clipget") {
            // Clipboard history item: retrieve full text by ID, then apply actionMode
            // Use direct pipes to avoid shell variable mangling of special chars/newlines

            // Copy to clipboard (skip if paste-only mode)
            if (actionMode !== "paste")
                Quickshell.execDetached(["sh", "-c",
                    "dms cl get \"$1\" | base64 -d | setsid dms cl copy",
                    "clipget", actionData]);

            // Type into focused window via wtype (delay lets launcher close first)
            if (actionMode === "paste")
                Quickshell.execDetached(["sh", "-c",
                    "sleep 0.15 && dms cl get \"$1\" | base64 -d | wtype -",
                    "clipget", actionData]);

            if (actionMode === "copy")
                ToastService?.showInfo("Copied from clipboard history");
        } else if (actionType === "settings") {
            // Open DMS Settings → Plugins → Personal Dictionary
            Quickshell.execDetached(["dms", "ipc", "call", "settings", "openWith", "plugins"]);
        }
    }

    // -------------------------------------------------------------------------
    // Paste Support (Shift+Enter)
    // -------------------------------------------------------------------------

    function getPasteText(item) {
        if (!item?.action) return null;
        const actionParts = item.action.split(":");
        if (actionParts[0] === "copy") return actionParts.slice(1).join(":");
        // For clipboard history items, find the preview from cached results
        if (actionParts[0] === "clipget") {
            const entryId = parseInt(actionParts[1]);
            for (let i = 0; i < clipboardResults.length; i++) {
                if (clipboardResults[i].id === entryId)
                    return clipboardResults[i].preview || null;
            }
        }
        return null;
    }

    function getPasteArgs(item) {
        if (!item?.action) return null;
        const actionParts = item.action.split(":");

        if (actionParts[0] === "clipget") {
            // Fetch full content by ID with base64 decode
            return ["sh", "-c", "dms cl get \"$1\" | base64 -d | setsid dms cl copy", "clipget", actionParts.slice(1).join(":")];
        }

        const text = getPasteText(item);
        if (!text) return null;

        const copyCommand = "if command -v dms >/dev/null 2>&1; then printf '%s' \"$1\" | setsid dms cl copy; else printf '%s' \"$1\" | wl-copy; fi";
        return ["sh", "-c", copyCommand, "copy", text];
    }

    // -------------------------------------------------------------------------
    // Trigger syncing
    // -------------------------------------------------------------------------

    onTriggerChanged: {
        if (!pluginService) return;
        pluginService.savePluginData("personalDictionary", "trigger", trigger);
        itemsChanged();
    }
}
