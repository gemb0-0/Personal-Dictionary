import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import qs.DCommon.Widgets

PluginSettings {
    id: root
    pluginId: "personalDictionary"

    // --- Entries state ---
    property var entries: []
    // Counter to force Repeater model rebinding (JS array changes
    // don't always trigger QML Repeater updates on their own)
    property int entryVersion: 0

    // Error message shown when add fails (e.g. duplicate shortcut)
    property string errorMessage: ""

    // Computed model that re-evaluates when entryVersion changes
    readonly property var entriesModel: {
        void(entryVersion);  // create binding dependency
        return entries;
    }

    Component.onCompleted: {
        loadEntries();
    }

    // Re-load entries when pluginService becomes available
    // (Component.onCompleted can fire before injection is done)
    onPluginServiceChanged: {
        if (pluginService)
            loadEntries();
    }

    function loadEntries() {
        var loaded = root.loadState("entries", []);
        if (!Array.isArray(loaded)) loaded = [];
        entries = loaded;
        entryVersion++;
    }

    function saveEntries() {
        root.saveState("entries", entries);
        entryVersion++;
    }

    function addEntry(shortcut, text) {
        if (!shortcut || shortcut.trim().length === 0) return false;
        if (!text || text.trim().length === 0) return false;

        // Check for duplicate shortcut
        for (let i = 0; i < entries.length; i++) {
            if (entries[i].shortcut === shortcut.trim()) {
                errorMessage = "Shortcut '" + shortcut.trim() + "' already exists.";
                return false;
            }
        }

        errorMessage = "";
        var updated = entries.slice();
        updated.push({ shortcut: shortcut.trim(), text: text.trim() });
        entries = updated;
        saveEntries();
        return true;
    }

    function removeEntry(index) {
        if (index < 0 || index >= entries.length) return;
        var updated = entries.slice();
        updated.splice(index, 1);
        entries = updated;
        saveEntries();
    }

    // -------------------------------------------------------------------------
    // Header
    // -------------------------------------------------------------------------

    StyledText {
        width: parent.width
        text: "Personal Dictionary"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Define shortcuts that expand to longer text. Type a shortcut in the launcher to find and copy the expanded text."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
        opacity: 0.3
    }

    // -------------------------------------------------------------------------
    // Plugin Settings
    // -------------------------------------------------------------------------

    StringSetting {
        settingKey: "trigger"
        label: "Trigger"
        description: "Prefix to activate in the launcher. Leave empty to always show results."
        placeholder: ""
        defaultValue: ""
    }

    SelectionSetting {
        settingKey: "actionMode"
        label: "Action on Select"
        description: "What happens when you select a shortcut from the launcher.<br><i><font color=\"" + Theme.primary + "\">Note: You can use Shift+Enter when using 'Copy' to copy &amp; paste directly.</font></i>"
        defaultValue: "copy"
        options: [
            { label: "Copy", value: "copy" },
            { label: "Paste only (wtype)", value: "paste" }
        ]
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
        opacity: 0.3
    }

    // -------------------------------------------------------------------------
    // Clipboard Search
    // -------------------------------------------------------------------------

    StyledText {
        width: parent.width
        text: "Clipboard Search"
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Medium
        color: Theme.surfaceText
    }

    ToggleSetting {
        settingKey: "clipboardEnabled"
        label: "Show Clipboard Results"
        description: "Search clipboard history alongside your shortcuts."
        defaultValue: true
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
        opacity: 0.3
    }
    // Add New Entry
    // -------------------------------------------------------------------------

    StyledText {
        width: parent.width
        text: "Add New Entry"
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Medium
        color: Theme.surfaceText
    }

    Row {
        width: parent.width
        spacing: Theme.spacingS

        // Shortcut input
        Rectangle {
            width: (parent.width - addButton.width - Theme.spacingS * 2) * 0.3
            height: 40
            radius: Theme.cornerRadius
            color: Theme.surfaceContainerHigh

            TextInput {
                id: shortcutInput
                anchors.fill: parent
                anchors.margins: Theme.spacingS
                color: Theme.surfaceText
                font.pixelSize: Theme.fontSizeSmall
                clip: true
                onTextChanged: root.errorMessage = ""
                verticalAlignment: TextInput.AlignVCenter

                Text {
                    anchors.fill: parent
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Shortcut"
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall
                    verticalAlignment: Text.AlignVCenter
                    visible: !shortcutInput.text && !shortcutInput.activeFocus
                }
            }
        }

        // Text input
        Rectangle {
            width: (parent.width - addButton.width - Theme.spacingS * 2) * 0.7
            height: 40
            radius: Theme.cornerRadius
            color: Theme.surfaceContainerHigh

            TextInput {
                id: textInput
                anchors.fill: parent
                anchors.margins: Theme.spacingS
                color: Theme.surfaceText
                font.pixelSize: Theme.fontSizeSmall
                clip: true
                verticalAlignment: TextInput.AlignVCenter

                Text {
                    anchors.fill: parent
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Expanded text"
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall
                    verticalAlignment: Text.AlignVCenter
                    visible: !textInput.text && !textInput.activeFocus
                }
            }
        }

        // Add button
        Rectangle {
            id: addButton
            width: 40
            height: 40
            radius: Theme.cornerRadius
            color: addMouseArea.containsMouse ? Theme.primaryContainer : Theme.surfaceContainerHighest

            DIcon {
                anchors.centerIn: parent
                name: "add"
                size: 20
                color: Theme.primary
            }

            MouseArea {
                id: addMouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.addEntry(shortcutInput.text, textInput.text)) {
                        shortcutInput.text = "";
                        textInput.text = "";
                    }
                }
            }
        }
    }

    // Duplicate shortcut error message
    StyledText {
        visible: root.errorMessage.length > 0
        width: parent.width
        text: root.errorMessage
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.error
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
        opacity: 0.3
    }

    // -------------------------------------------------------------------------
    // Entries List
    // -------------------------------------------------------------------------

    StyledText {
        width: parent.width
        text: "Saved Entries (" + entries.length + ")"
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Medium
        color: Theme.surfaceText
    }

    Column {
        width: parent.width
        spacing: Theme.spacingXS

        Repeater {
            model: root.entriesModel

            Rectangle {
                required property var modelData
                required property int index
                width: parent.width
                height: 48
                radius: Theme.cornerRadius
                color: Theme.surfaceContainerHigh

                Row {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingS
                    spacing: Theme.spacingS

                    // Shortcut badge
                    Rectangle {
                        width: shortcutLabel.implicitWidth + Theme.spacingM
                        height: 28
                        radius: Theme.cornerRadius
                        color: Theme.primaryContainer
                        anchors.verticalCenter: parent.verticalCenter

                        StyledText {
                            id: shortcutLabel
                            anchors.centerIn: parent
                            text: modelData.shortcut
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Bold
                            color: Theme.onPrimaryContainer
                        }
                    }

                    // Arrow
                    StyledText {
                        text: "→"
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Expanded text
                    StyledText {
                        width: parent.width - shortcutLabel.width - deleteButton.width - Theme.spacingM * 4
                        text: modelData.text
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceText
                        elide: Text.ElideRight
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Delete button
                    Rectangle {
                        id: deleteButton
                        width: 28
                        height: 28
                        radius: 14
                        color: deleteMouseArea.containsMouse ? Theme.errorContainer : "transparent"
                        anchors.verticalCenter: parent.verticalCenter

                        DIcon {
                            anchors.centerIn: parent
                            name: "close"
                            size: 16
                            color: deleteMouseArea.containsMouse ? Theme.onErrorContainer : Theme.surfaceVariantText
                        }

                        MouseArea {
                            id: deleteMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.removeEntry(index)
                        }
                    }
                }
            }
        }

        // Empty state
        StyledText {
            visible: root.entries.length === 0
            width: parent.width
            text: "No entries yet. Add your first shortcut above!"
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            horizontalAlignment: Text.AlignHCenter
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.outline
        opacity: 0.3
    }

    // -------------------------------------------------------------------------
    // Usage Instructions
    // -------------------------------------------------------------------------

    StyledText {
        width: parent.width
        text: "Usage"
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Medium
        color: Theme.surfaceText
    }

    Column {
        width: parent.width
        spacing: Theme.spacingXS
        leftPadding: Theme.spacingM
        bottomPadding: Theme.spacingL

        Repeater {
            model: [
                "1. Open Launcher (Ctrl+Space or click launcher button)",
                "2. Type a saved shortcut (e.g., 'gg')",
                "3. Press Enter to copy the expanded text to clipboard",
                "4. Press Shift+Enter to paste directly into the focused app"
            ]

            StyledText {
                required property string modelData
                text: modelData
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }
        }
    }
}
