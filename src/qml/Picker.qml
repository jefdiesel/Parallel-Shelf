import QtQuick 2.15
import "catalog.js" as Catalog

// The file window when Qt.labs.folderlistmodel is absent: whoever hears
// listed(path) answers with show(path, entries).
FileList {
    id: box

    property var entries: []

    onSearched: rebuildRows()
    onOpenDir: function (path) {
        if (!path) return
        clearSearch()
        loading = true
        listed(path)
    }

    function openAt(path) {
        clearSearch()
        here = path || rootForThisOs()
        entries = []
        rows = []
        loading = true
        picking = true
        listed(here)
        focusSearch()
    }

    function show(path, nextEntries) {
        var nextHere = path || here
        if (nextHere !== here) clearSearch()
        here = nextHere
        entries = nextEntries || []
        loading = false
        picking = true
        rebuildRows()
        focusSearch()
    }

    function rebuildRows() {
        setRows(Catalog.pickerRows(entries, searchInput.text))
    }

    function pickNamed(name) {
        return pickListed(name)
    }
}
