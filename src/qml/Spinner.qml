import QtQuick 2.15

// The loading circle. It turns only while it shows.
Canvas {
    id: circle

    property color ink: "#f5fbff"

    implicitWidth: 32
    implicitHeight: 32

    NumberAnimation on rotation {
        running: circle.visible
        from: 0
        to: 360
        duration: 900
        loops: Animation.Infinite
    }

    onPaint: {
        var ctx = getContext("2d")
        if (!ctx || width < 4 || height < 4)
            return
        ctx.reset()
        ctx.lineWidth = 2.5
        ctx.strokeStyle = circle.ink
        ctx.lineCap = "round"
        ctx.beginPath()
        ctx.arc(width / 2, height / 2, Math.min(width, height) / 2 - 2, -Math.PI / 2, Math.PI)
        ctx.stroke()
    }
    onInkChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
}
