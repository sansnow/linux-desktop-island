import QtQuick
Canvas {
    id: chart
    required property var metrics
    property var samples: metrics.history
    property bool showScale:true
    required property string metric
    required property color tint
    property string second: ""
    property real ceiling: 100
    readonly property real peak: {
        if (ceiling) return ceiling
        const primary = metric, secondary = second
        let maximum = 1
        for (const s of chart.samples)
            maximum = Math.max(maximum, s[primary] || 0, s[secondary] || 0)
        return maximum * 1.12
    }
    onMetricChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onSamplesChanged:if(visible)requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        const series = chart.samples
        if (!series.length) return
        const baseline = height-1
        ctx.lineWidth = .75
        ctx.strokeStyle = "#404045"
        ctx.beginPath()
        ctx.moveTo(0,baseline);ctx.lineTo(width,baseline)
        for(let x=0;x<width;x+=5){ ctx.moveTo(x,5);ctx.lineTo(x+1,5) }
        ctx.stroke()
        const scale = chart.peak, span = height-6
        function trace(key,ink) {
            const count = Math.max(1,series.length-1)
            const dx = width/count
            const x0 = width-(series.length-1)*dx
            const y = s => baseline-Math.min(1,s[key]/scale)*span
            let segment = false
            ctx.beginPath()
            series.forEach((s,i)=>{
                if (s[key]==null) { segment=false;return }
                const x=x0+i*dx
                if (!segment) ctx.moveTo(x,y(s));else ctx.lineTo(x,y(s))
                segment=true
            })
            ctx.strokeStyle=ink;ctx.lineJoin="round";ctx.lineWidth=1.55;ctx.stroke()
            if (!segment) return
            ctx.lineTo(width,baseline);ctx.lineTo(x0,baseline);ctx.closePath()
            const shade=ctx.createLinearGradient(0,0,0,height)
            shade.addColorStop(0,Qt.rgba(ink.r,ink.g,ink.b,.36))
            shade.addColorStop(1,Qt.rgba(ink.r,ink.g,ink.b,.025))
            ctx.fillStyle=shade;ctx.fill()
            ctx.beginPath();ctx.arc(width-2,y(series[series.length-1]),2,0,Math.PI*2);ctx.fillStyle=ink;ctx.fill()
        }
        if(second) trace(second,Qt.rgba(1,.57,.15,1))
        trace(metric,tint)
    }
    Caption {
        visible:chart.showScale
        text: chart.ceiling ? "100%" : chart.metric==="power" ? chart.metrics.watts(chart.peak) : chart.metrics.rate(chart.peak)
        font.pixelSize: 9; color: "#a8a8aa"
        Rectangle { anchors.fill: parent; anchors.margins: -1; radius: 3; color: "#202022"; z: -1 }
    }
    HoverHandler { id: pointer;cursorShape:Qt.CrossCursor }
    Item {
        anchors.fill:parent
        visible:pointer.hovered && !!reading
        readonly property var samples:pointer.hovered ? chart.samples : []
        readonly property int idx:Math.round(Math.min(1,Math.max(0,pointer.point.position.x/Math.max(1,width)))*(samples.length-1))
        readonly property var reading:samples[idx]
        readonly property real pos:width*(samples.length<=1 ? 1 : idx/(samples.length-1))
        function value(key) {
            const v=reading?.[key]
            return v==null ? "—" : key==="power" ? chart.metrics.watts(v) : chart.ceiling ? chart.metrics.percent(v) : chart.metrics.rate(v)
        }
        Rectangle {x:parent.pos;width:1;height:parent.height;color:"#aaededed"}
        Rectangle {
            x:Math.max(0,Math.min(parent.width-width,parent.pos-width/2))
            width:hint.implicitWidth+16;height:23;radius:8
            color:"#fa28282d";border.color:"#45ffffff"
            Caption {
                id:hint;anchors.centerIn:parent;font.pixelSize:10
                text:parent.parent.reading ? Qt.formatTime(new Date(parent.parent.reading.time),"hh:mm:ss")+"    "+parent.parent.value(chart.metric)
                    +(chart.second ? "   /   "+parent.parent.value(chart.second) : "") : ""
            }
        }
    }
}
