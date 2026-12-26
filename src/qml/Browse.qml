import QtQuick 2.15
import Qt.labs.folderlistmodel 2.15
import QtCore
import "catalog.js" as Catalog

// Lists files in this view, where the user's home folder is visible.
// The plugin process often cannot read ~/Downloads (Mac TCC). Native
// FileDialog sheets onto Basecamp's hidden Offscreen window.
FileList {
    id: box

    property var recentDirs: []
    property var activeRecentSources: []
    property bool rebuildQueued: false

    onSearched: rebuildRows()
    onOpenDir: function (path) { go(path) }

    function openRecent() {
        if (saveFolder) {
            openAt(defaultDir())
            return
        }
        scan.active = false
        clearSearch()
        here = ""
        recentMode = true
        activeRecentSources = []
        picking = true
        var sources = computeRecentSources()
        activeRecentSources = sources
        loading = sources.length > 0
        rows = []
        rebuildRows()
        focusSearch()
    }

    function openAt(path) {
        if (!path && !saveFolder) {
            openRecent()
            return
        }
        clearSearch()
        go(path)
        picking = true
        focusSearch()
    }

    function show(path, rows) {
        openAt(path)
    }

    function normalizeDir(path) {
        var s = Catalog.pathOf(path)
        if (!s || s.charAt(0) !== "/") return ""
        if (s.length > 1) s = s.replace(/\/+$/, "")
        return s
    }

    function computeRecentSources() {
        var out = []
        var seen = {}
        function add(path, label) {
            var p = normalizeDir(path)
            if (!p || seen[p]) return
            seen[p] = true
            out.push({ path: p, label: label || Catalog.fileNameOf(p) })
        }
        var custom = box.recentDirs
        var i
        if (custom && custom.length > 0) {
            for (i = 0; i < custom.length; i++) {
                var item = custom[i]
                if (typeof item === "string") add(item, "")
                else if (item && item.path) add(item.path, item.label || "")
            }
            return out
        }
        add(standardDir(StandardPaths.DownloadLocation), "Downloads")
        add(standardDir(StandardPaths.DesktopLocation), "Desktop")
        add(standardDir(StandardPaths.DocumentsLocation), "Documents")
        return out
    }

    function go(path) {
        var s = String(path || "").replace(/^\s+|\s+$/g, "")
        if (s.indexOf("file:") === 0) {
            s = s.replace(/^file:\/\//, "")
            if (s.charAt(0) !== "/") s = "/" + s
        }
        if (!s || s.charAt(0) !== "/") s = defaultDir() || rootForThisOs()
        if (s.length > 1 && s.charAt(s.length - 1) === "/") s = s.substring(0, s.length - 1)
        // Recreate the model with a real folder. An empty FolderListModel
        // sticks on the working directory and never picks up the new path.
        scan.active = false
        recentMode = false
        activeRecentSources = []
        clearSearch()
        here = s
        rows = []
        loading = true
        scan.sourceComponent = folderComp
        scan.active = true
        if (picking) focusSearch()
    }

    // StandardPaths gives file: URLs; "" when the folder kind is unknown.
    function standardDir(kind) {
        try {
            var u = String(StandardPaths.writableLocation(kind) || "")
            u = u.replace(/^file:\/\//, "")
            if (u && u.charAt(0) !== "/") u = "/" + u
            return u ? decodeURIComponent(u).replace(/\/+$/, "") : ""
        } catch (e) {
            return ""
        }
    }

    // Where Choose file opens when not in Recent: Downloads, then home.
    function defaultDir() {
        return standardDir(StandardPaths.DownloadLocation) || standardDir(StandardPaths.HomeLocation)
    }

    readonly property bool onMac: Qt.platform.os === "osx" || Qt.platform.os === "macos"
    readonly property var shortcuts: {
        var list = [
            { label: "Downloads", name: "downloads", kind: StandardPaths.DownloadLocation },
            { label: "Documents", name: "documents", kind: StandardPaths.DocumentsLocation },
            { label: "Desktop", name: "desktop", kind: StandardPaths.DesktopLocation }
        ]
        // iCloud Drive and Apple Books' iCloud folder (each book is a *.epub folder).
        if (onMac) {
            list.push({ label: "iCloud", name: "icloud", kind: StandardPaths.HomeLocation,
                        sub: "/Library/Mobile Documents/com~apple~CloudDocs" })
            list.push({ label: "Books", name: "books", kind: StandardPaths.HomeLocation,
                        sub: "/Library/Mobile Documents/iCloud~com~apple~iBooks/Documents" })
        }
        list.push({ label: "Music", name: "music", kind: StandardPaths.MusicLocation })
        list.push({ label: "Home", name: "home", kind: StandardPaths.HomeLocation })
        return list
    }

    function placeDir(item) {
        if (!item) return ""
        var base = standardDir(item.kind)
        if (!base) return ""
        return item.sub ? base + item.sub : base
    }

    function readFolderModel(m, folderLabel) {
        var out = []
        if (!m) return out
        var i
        for (i = 0; i < m.count; i++) {
            var name = String(m.get(i, "fileName") || "")
            if (!name) continue
            var isDir = !!m.get(i, "fileIsDir")
            var path = ""
            try { path = String(m.get(i, "filePath") || "") } catch (e) { path = "" }
            if (!path) {
                var u = ""
                try { u = String(m.get(i, "fileUrl") || "") } catch (e2) { u = "" }
                path = Catalog.pathOf(u)
            }
            if (!path) continue
            var size = 0
            try { size = Number(m.get(i, "fileSize")) || 0 } catch (e3) { size = 0 }
            var mod = null
            try { mod = m.get(i, "fileModified") } catch (e4) { mod = null }
            out.push({
                name: name,
                path: path,
                dir: isDir,
                size: size,
                modified: mod,
                folderLabel: folderLabel || ""
            })
        }
        return out
    }

    function scheduleRebuild() {
        if (rebuildQueued) return
        rebuildQueued = true
        Qt.callLater(function () {
            rebuildQueued = false
            box.rebuildRows()
        })
    }

    function rebuildRows() {
        var raw = []
        var anyLoading = false
        var i
        if (recentMode) {
            for (i = 0; i < recentScans.count; i++) {
                var rec = recentScans.itemAt(i)
                if (!rec || !rec.flm) continue
                if (rec.flm.status === FolderListModel.Loading)
                    anyLoading = true
                var part = readFolderModel(rec.flm, rec.modelData ? rec.modelData.label : "")
                var j
                for (j = 0; j < part.length; j++) raw.push(part[j])
            }
            var nextRecent = Catalog.recentPickerRows(raw, searchInput.text, Catalog.RECENT_MAX)
            loading = anyLoading && nextRecent.length === 0
            setRows(nextRecent)
        } else {
            var m = scan.item
            if (m) {
                if (m.status === FolderListModel.Loading) anyLoading = true
                raw = readFolderModel(m, "")
            }
            var nextRows = Catalog.pickerRows(raw, searchInput.text)
            loading = anyLoading && nextRows.length === 0
            setRows(nextRows)
        }
    }

    function pickNamed(name) {
        var i
        var shown = pickListed(name)
        if (shown) return shown
        var listing = !recentMode ? scan.item : null
        if (!listing) return ""
        for (i = 0; i < listing.count; i++) {
            if (listing.get(i, "fileName") !== name) continue
            var path = ""
            try { path = String(listing.get(i, "filePath") || "") } catch (e) { path = "" }
            if (!path) path = Catalog.pathOf(String(listing.get(i, "fileUrl") || ""))
            var bytes = 0
            try { bytes = Number(listing.get(i, "fileSize")) || 0 } catch (e2) { bytes = 0 }
            picking = false
            picked(path, bytes)
            return path
        }
        return ""
    }

    function looksLikeFile(path) {
        var slash = path.lastIndexOf("/")
        if (slash <= 0) return false
        var last = path.substring(slash + 1)
        if (last.indexOf(".") > 0) return true
        var parent = path.substring(0, slash)
        var pslash = parent.lastIndexOf("/")
        var folder = pslash >= 0 ? parent.substring(pslash + 1) : parent
        return ["Downloads", "Desktop", "Documents", "Movies", "Music", "Pictures"].indexOf(folder) >= 0
            && last.length > 0
    }

    Component {
        id: folderComp
        FolderListModel {
            showDirs: true
            showFiles: true
            showDirsFirst: false
            showDotAndDotDot: false
            caseSensitive: false
            nameFilters: ["*.pdf", "*.epub", "*.txt", "*.md"]
            folder: "file://" + box.here
            onStatusChanged: {
                if (status === FolderListModel.Ready) {
                    if (count === 0 && box.looksLikeFile(box.here)) {
                        box.up()
                        return
                    }
                    box.rebuildRows()
                } else {
                    box.scheduleRebuild()
                }
            }
            onCountChanged: box.scheduleRebuild()
        }
    }

    Loader { id: scan }

    Repeater {
        id: recentScans
        model: (box.picking && box.recentMode) ? box.activeRecentSources : []
        delegate: Item {
            id: recItem
            required property var modelData
            property alias flm: recFlm
            visible: false

            FolderListModel {
                id: recFlm
                showDirs: false
                showFiles: true
                showDotAndDotDot: false
                caseSensitive: false
                nameFilters: ["*.pdf", "*.epub", "*.txt", "*.md"]
                folder: (recItem.modelData && recItem.modelData.path)
                        ? ("file://" + recItem.modelData.path) : ""
                onStatusChanged: {
                    if (status === FolderListModel.Ready) box.rebuildRows()
                    else box.scheduleRebuild()
                }
                onCountChanged: box.scheduleRebuild()
            }
        }
    }

    places: [
        ShelfButton {
            objectName: "shelf.pick.recent"
            pal: box.pal
            compact: true
            visible: !box.saveFolder
            active: box.recentMode
            text: Lang.t("Recent")
            onClicked: box.openRecent()
        },
        Repeater {
            model: box.shortcuts
            ShelfButton {
                id: placeBtn
                required property var modelData
                objectName: "shelf.picker." + placeBtn.modelData.name
                pal: box.pal
                compact: true
                active: !box.recentMode && box.here !== ""
                        && box.here === box.placeDir(placeBtn.modelData)
                text: Lang.t(placeBtn.modelData.label)
                onClicked: {
                    var d = box.placeDir(placeBtn.modelData)
                    if (d) box.go(d)
                }
            }
        }
    ]
}
