pragma Singleton
import QtQml
import "lang.mjs" as Lang
import "serbian.mjs" as Serbian

// The language of the app: English, or Serbian where serbian.mjs has the text. Whatever is shown goes through t();
// a binding that calls it is worked out anew when the language changes. The choice is kept by Library.qml.
QtObject {
    property bool serbian: false
    property var to: null
    onSerbianChanged: if (serbian && !to) to = Lang.make(Serbian.TEXTS)
    function t(text) { return serbian && to ? to(text) : text }
}
