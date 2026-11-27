import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui/expressive"
import ".."
import "."

// Weather Style: Minimal ("minimal") — 1:1 PIXEL-FAITHFUL port of approved ws5 WeatherCalendarMixPage.qml!
// Drawn at exact 625 x 537 design coordinates and scaled smoothly into BlankPanel / PanelEditor:
// - Page 0 (Overview): 158px Continuous 24h Sky/Mountain/Pine Banner + Split Month Calendar (318px) & Day Outlook Card
// - Page 1 (Forecast): 174px Clean Low-Orbit Earth Banner (NO red pin, NO moon light, dark night Earth + real city lights, ZERO orange rim)
//                      + 44px 5 Compact Hourly Pills + Switchable 5-Day Outlook / 3-Card Atmosphere Telemetry Deck
Item {
    id: wrap

    property bool running: true
    property real cornerRadius: 20

    readonly property real sx: width > 0 ? width / 625.0 : 1.0
    readonly property real sy: height > 0 ? height / 537.0 : 1.0

    property int subPage: 0         // 0 = Overview, 1 = Forecast
    property int bottomMode: 0      // 0 = 5-Day Outlook, 1 = Atmosphere Telemetry
    property int selectedDayIdx: 0  // 0..4 forecast day
    property int selectedHourIdx: 0 // 0..4 hourly slot

    readonly property bool isLight: ThemeBackend.isLightTheme
    readonly property bool glass: ThemeBackend.liquidGlass
    function readableTint(c) {
        if (!c) return "#81d3dd";
        const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
        if (!isLight && lum < 0.34) return Qt.lighter(c, 1.55);
        if (isLight && lum > 0.68) return Qt.darker(c, 1.45);
        return c;
    }
    readonly property color cAccent: readableTint(ThemeBackend.mauve)
    readonly property color cAccent2: readableTint(ThemeBackend.sapphire)
    readonly property color cAccentCont: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, isLight ? 0.18 : 0.22)
    readonly property color cCard: glass
        ? Qt.rgba(ThemeBackend.surface0.r, ThemeBackend.surface0.g, ThemeBackend.surface0.b, isLight ? 0.56 : 0.42)
        : ThemeBackend.surface0
    readonly property color cSurf1: ThemeBackend.surface1
    readonly property color cOutline: Qt.rgba(ThemeBackend.surface2.r, ThemeBackend.surface2.g, ThemeBackend.surface2.b, 0.48)
    readonly property color onAccent: (0.2126 * cAccent.r + 0.7152 * cAccent.g + 0.0722 * cAccent.b) > 0.52 ? "#0b0e14" : "#ffffff"

    // Live clock
    property var nowDate: new Date()
    Timer {
        interval: 30000
        running: wrap.running && wrap.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: wrap.nowDate = new Date()
    }
    readonly property real liveHour: nowDate.getHours() + nowDate.getMinutes() / 60.0
    property int viewMonth: nowDate.getMonth()
    property int viewYear: nowDate.getFullYear()
    property int selectedCalDay: nowDate.getDate()

    readonly property var monthNames: ["January","February","March","April","May","June","July","August","September","October","November","December"]
    readonly property var dayNames: ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
    readonly property int daysInMonth: new Date(viewYear, viewMonth + 1, 0).getDate()
    readonly property int firstWeekday: new Date(viewYear, viewMonth, 1).getDay()

    // Real weather & location data
    readonly property var forecastList: SmartWeatherData.forecast || []
    readonly property var dayObj: forecastList.length > 0 ? (forecastList[Math.min(selectedDayIdx, forecastList.length - 1)] || forecastList[0]) : null
    readonly property var hourlyList: {
        const raw = (dayObj && dayObj.hourly && dayObj.hourly.length > 0) ? dayObj.hourly : [];
        if (raw.length >= 5) return raw.slice(0, 5);
        const base = Math.round(curTemp);
        return [
            { time: "09:00", temp: base - 1, icon: "󰖙", cond: "Morning" },
            { time: "12:00", temp: base + 2, icon: "󰖙", cond: "Noon"    },
            { time: "15:00", temp: base + 1, icon: "󰖕", cond: "Warm"    },
            { time: "18:00", temp: base - 1, icon: "󰖛", cond: "Dusk"    },
            { time: "21:00", temp: base - 3, icon: "󰖔", cond: "Night"   }
        ];
    }
    readonly property var activeHourItem: hourlyList[Math.min(selectedHourIdx, Math.max(0, hourlyList.length - 1))] || hourlyList[0]
    readonly property real forecastHour: SmartWeatherData.parseHourFloat(activeHourItem ? activeHourItem.time : "", liveHour)
    readonly property real forecastYaw: {
        const h = forecastHour;
        if (h >= 7.0 && h <= 16.0) return -0.96 + ((h - 7.0) / 9.0) * 0.20;
        if (h > 16.0 && h < 20.0) return -0.76 + ((h - 16.0) / 4.0) * 1.72;
        if (h >= 20.0 || h < 5.0) return 0.96;
        return 0.96 - ((h - 5.0) / 2.0) * 1.92;
    }

    readonly property real curTemp: (selectedDayIdx === 0 && SmartWeatherData.hasLiveData) ? SmartWeatherData.currentTemp : (dayObj ? dayObj.max : 0)
    readonly property real curFeels: dayObj ? dayObj.feels_like : curTemp
    readonly property int curHum: dayObj ? Math.round(dayObj.humidity) : 0
    readonly property real curWind: dayObj ? Number(dayObj.wind || 0) : 0
    readonly property int curPop: dayObj ? Math.round(dayObj.pop || 0) : 0
    readonly property string curDesc: dayObj ? dayObj.desc : "Weather"
    readonly property string cityLabel: SmartWeatherData.cityName || "Local Weather"
    readonly property real locLat: (Location.latitude !== undefined && !isNaN(Number(Location.latitude))) ? Number(Location.latitude) : 13.75
    readonly property real locLon: (Location.longitude !== undefined && !isNaN(Number(Location.longitude))) ? Number(Location.longitude) : 100.50

    readonly property real minWeekTemp: {
        let m = 99;
        for (let i = 0; i < forecastList.length; i++) m = Math.min(m, Number(forecastList[i].min || 20));
        return m < 90 ? m : 20;
    }
    readonly property real maxWeekTemp: {
        let m = -99;
        for (let i = 0; i < forecastList.length; i++) m = Math.max(m, Number(forecastList[i].max || 35));
        return m > -90 ? m : 35;
    }

    property real atmTime: 0
    FrameAnimation {
        running: wrap.visible && wrap.running && wrap.subPage === 1 && wrap.bottomMode === 1
        onTriggered: {
            wrap.atmTime += Math.min(0.033, Math.max(0.004, frameTime));
            atmDeck.repaintAll();
        }
    }

    // Exact 625 x 537 Design Canvas scaled smoothly into BlankPanel
    Rectangle {
        id: root
        width: 625
        height: 537
        transform: Scale { xScale: wrap.sx; yScale: wrap.sy }
        radius: wrap.cornerRadius
        color: wrap.glass ? "transparent" : ThemeBackend.base
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 9

            // ── TOP BAR (26px) ──
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: false
                Layout.preferredHeight: 26; Layout.maximumHeight: 26
                spacing: 8

                Text { text: "󰍎"; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: wrap.cAccent }
                Text { text: wrap.cityLabel; font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: ThemeBackend.text }
                Text {
                    text: "·  " + wrap.curDesc
                    font.family: ThemeBackend.fontFamily; font.pixelSize: 11; color: ThemeBackend.subtext1
                    elide: Text.ElideRight; Layout.fillWidth: true
                }

                Rectangle {
                    height: 24; width: 160; radius: 12
                    color: wrap.cCard; border.width: 1; border.color: wrap.cOutline
                    Rectangle {
                        y: 2; width: (parent.width - 4) / 2; height: parent.height - 4; radius: 10
                        x: 2 + wrap.subPage * width
                        Behavior on x { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                        color: wrap.cAccentCont
                    }
                    Row {
                        anchors.fill: parent; anchors.margins: 2
                        Repeater {
                            model: ["Overview", "Forecast"]
                            Item {
                                required property string modelData; required property int index
                                width: parent.width / 2; height: parent.height
                                Text { anchors.centerIn: parent; text: modelData; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: wrap.subPage === index ? Font.Bold : Font.Medium; color: wrap.subPage === index ? wrap.cAccent : ThemeBackend.subtext1 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (wrap.subPage !== index) { Sounds.playSfx("reusables/clickbutton/click.wav", 0.7); wrap.subPage = index; } } }
                            }
                        }
                    }
                }
            }

            // ── 2-PAGE HORIZONTAL SPRING VIEWPORT ──
            Item {
                id: viewport
                Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                property real slideX: -wrap.subPage * width
                Behavior on slideX { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }

                Row {
                    x: viewport.slideX
                    height: viewport.height

                    // ═════════════════════════════════════════════════════════════════
                    // PAGE 0: OVERVIEW — 158px Mountain Banner + 318px Month Calendar + Day Outlook Card
                    // ═════════════════════════════════════════════════════════════════
                    ColumnLayout {
                        width: viewport.width; height: viewport.height; spacing: 10

                        MinimalWeatherSkyBanner {
                            Layout.fillWidth: true; Layout.fillHeight: false
                            Layout.preferredHeight: 168; Layout.maximumHeight: 168
                            hour: wrap.liveHour
                            temperature: wrap.curTemp
                            feelsLike: wrap.curFeels
                            humidity: wrap.curHum
                            windSpeed: wrap.curWind
                            windUnit: SmartWeatherData.windUnit
                            dayShortName: wrap.dayNames[new Date(wrap.viewYear, wrap.viewMonth, wrap.selectedCalDay).getDay()]
                            monthYearLabel: wrap.monthNames[wrap.viewMonth].slice(0, 3) + " " + wrap.viewYear
                            dayNumber: wrap.selectedCalDay
                            subNote: Qt.formatTime(wrap.nowDate, "HH:mm") + " · " + wrap.curDesc
                            active: wrap.running && wrap.visible && wrap.subPage === 0
                        }

                        RowLayout {
                            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10

                            // Left (318px): Exact ws5 Month Calendar
                            Rectangle {
                                Layout.preferredWidth: 318; Layout.fillHeight: true; radius: 20
                                color: wrap.cCard; border.width: 1; border.color: wrap.cOutline

                                ColumnLayout {
                                    anchors.fill: parent; anchors.margins: 12; spacing: 6
                                    RowLayout {
                                        Layout.fillWidth: true; Layout.fillHeight: false; spacing: 6
                                        Text { text: wrap.monthNames[wrap.viewMonth] + " " + wrap.viewYear; font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text }
                                        Rectangle {
                                            visible: wrap.selectedCalDay !== wrap.nowDate.getDate() || wrap.viewMonth !== wrap.nowDate.getMonth() || wrap.viewYear !== wrap.nowDate.getFullYear()
                                            height: 20; width: 44; radius: 10; color: wrap.cAccentCont
                                            Text { anchors.centerIn: parent; text: "Today"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: wrap.cAccent }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sounds.playSfx("reusables/clickbutton/click.wav", 0.6); wrap.viewYear = wrap.nowDate.getFullYear(); wrap.viewMonth = wrap.nowDate.getMonth(); wrap.selectedCalDay = wrap.nowDate.getDate(); } }
                                        }
                                        Item { Layout.fillWidth: true }
                                        Rectangle {
                                            width: 22; height: 22; radius: 11; color: wrap.cSurf1
                                            Text { anchors.centerIn: parent; text: "󰅁"; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: ThemeBackend.text }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sounds.playSfx("reusables/draggable/tick.wav", 0.5); if (wrap.viewMonth === 0) { wrap.viewMonth = 11; wrap.viewYear--; } else wrap.viewMonth--; wrap.selectedCalDay = Math.min(wrap.selectedCalDay, new Date(wrap.viewYear, wrap.viewMonth + 1, 0).getDate()); } }
                                        }
                                        Rectangle {
                                            width: 22; height: 22; radius: 11; color: wrap.cSurf1
                                            Text { anchors.centerIn: parent; text: "󰅂"; font.family: ThemeBackend.iconFont; font.pixelSize: 12; color: ThemeBackend.text }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sounds.playSfx("reusables/draggable/tick.wav", 0.5); if (wrap.viewMonth === 11) { wrap.viewMonth = 0; wrap.viewYear++; } else wrap.viewMonth++; wrap.selectedCalDay = Math.min(wrap.selectedCalDay, new Date(wrap.viewYear, wrap.viewMonth + 1, 0).getDate()); } }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true; Layout.fillHeight: false; spacing: 2
                                        Repeater {
                                            model: ["S","M","T","W","T","F","S"]
                                            Text { required property string modelData; required property int index; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: modelData; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold; color: (index === 0 || index === 6) ? wrap.cAccent2 : ThemeBackend.subtext1 }
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true; Layout.fillHeight: true
                                        columns: 7; rowSpacing: 2; columnSpacing: 3
                                        Repeater {
                                            model: 42
                                            Item {
                                                required property int index
                                                readonly property int dayNum: index - wrap.firstWeekday + 1
                                                readonly property bool valid: dayNum >= 1 && dayNum <= wrap.daysInMonth
                                                readonly property bool isSel: valid && dayNum === wrap.selectedCalDay
                                                readonly property bool isToday: valid && dayNum === wrap.nowDate.getDate() && wrap.viewMonth === wrap.nowDate.getMonth() && wrap.viewYear === wrap.nowDate.getFullYear()
                                                Layout.fillWidth: true; Layout.fillHeight: true

                                                Rectangle {
                                                    anchors.centerIn: parent; width: Math.min(parent.width, 32); height: Math.min(parent.height, 26)
                                                    radius: isSel ? 8 : 13
                                                    Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                                                    color: isSel ? wrap.cAccent : (isToday ? Qt.rgba(wrap.cAccent.r, wrap.cAccent.g, wrap.cAccent.b, 0.20) : (cm.containsMouse && valid ? wrap.cSurf1 : "transparent"))
                                                    border.width: isToday && !isSel ? 1 : 0; border.color: wrap.cAccent
                                                    Text { anchors.centerIn: parent; visible: valid; text: String(dayNum); font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: (isSel || isToday) ? Font.Bold : Font.Normal; color: isSel ? wrap.onAccent : (isToday ? wrap.cAccent : ThemeBackend.text) }
                                                }
                                                MouseArea { id: cm; anchors.fill: parent; enabled: valid; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Sounds.playSfx("reusables/draggable/tick.wav", 0.5); wrap.selectedCalDay = dayNum; } }
                                            }
                                        }
                                    }
                                }
                            }

                            // Right: Day Weather Summary & Upcoming Days Outlook
                            Rectangle {
                                Layout.fillWidth: true; Layout.fillHeight: true; radius: 20
                                color: wrap.cCard; border.width: 1; border.color: wrap.cOutline

                                ColumnLayout {
                                    anchors.fill: parent; anchors.margins: 12; spacing: 8
                                    RowLayout {
                                        Layout.fillWidth: true; Layout.fillHeight: false
                                        Text { text: "Outlook · " + wrap.monthNames[wrap.viewMonth].slice(0, 3) + " " + wrap.selectedCalDay; font.family: ThemeBackend.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: ThemeBackend.text }
                                        Item { Layout.fillWidth: true }
                                        Text { text: wrap.dayObj ? ("󰖛 " + wrap.dayObj.sunset) : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: wrap.cAccent }
                                    }

                                    Repeater {
                                        model: Math.min(4, wrap.forecastList.length)
                                        Rectangle {
                                            required property int index
                                            readonly property var fItem: wrap.forecastList[index]
                                            readonly property bool sel: wrap.selectedDayIdx === index
                                            Layout.fillWidth: true; Layout.fillHeight: true; radius: 12
                                            color: sel ? Qt.rgba(wrap.cAccent.r, wrap.cAccent.g, wrap.cAccent.b, 0.16) : wrap.cSurf1
                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                                                Rectangle { width: 3; height: parent.height - 14; radius: 1.5; color: sel ? wrap.cAccent : wrap.cAccent2 }
                                                Text { text: fItem ? (fItem.icon || "󰖙") : ""; font.family: ThemeBackend.iconFont; font.pixelSize: 16; color: sel ? wrap.cAccent : ThemeBackend.text }
                                                ColumnLayout {
                                                    Layout.fillWidth: true; spacing: 0
                                                    Text { text: fItem ? fItem.day : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold; color: ThemeBackend.text }
                                                    Text { text: fItem ? fItem.desc : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; color: ThemeBackend.subtext1; elide: Text.ElideRight; Layout.fillWidth: true }
                                                }
                                                Text { text: fItem ? (Math.round(fItem.max) + "° / " + Math.round(fItem.min) + "°") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: sel ? wrap.cAccent : ThemeBackend.subtext0 }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sounds.playSfx("reusables/draggable/tick.wav", 0.55); wrap.selectedDayIdx = index; wrap.selectedHourIdx = 0; } }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ═════════════════════════════════════════════════════════════════
                    // PAGE 1: FORECAST — 174px Clean Low-Orbit Earth + 44px Hourly Pills + 5-Day / Atmosphere
                    // ═════════════════════════════════════════════════════════════════
                    ColumnLayout {
                        width: viewport.width; height: viewport.height; spacing: 9

                        MinimalWeatherOrbitBanner {
                            id: orbitBanner
                            Layout.fillWidth: true; Layout.fillHeight: false
                            Layout.preferredHeight: 174; Layout.maximumHeight: 174
                            solarHour: wrap.forecastHour
                            camYawOffset: wrap.forecastYaw
                            locLat: wrap.locLat
                            locLon: wrap.locLon
                            headerTag: (wrap.activeHourItem ? wrap.activeHourItem.time : "--:--") + " · " + (wrap.forecastHour >= 18.5 || wrap.forecastHour < 6.0 ? "Night Orbit" : "Day Orbit")
                            tempBadge: (wrap.activeHourItem && !isNaN(wrap.activeHourItem.temp)) ? (Math.round(wrap.activeHourItem.temp) + SmartWeatherData.unitSym) : "--°"
                            active: wrap.running && wrap.visible && wrap.subPage === 1
                        }

                        // 5 Compact Hourly Pills (Exact 44px!)
                        RowLayout {
                            Layout.fillWidth: true; Layout.fillHeight: false
                            Layout.preferredHeight: 44; Layout.minimumHeight: 44; Layout.maximumHeight: 44
                            spacing: 6

                            Repeater {
                                model: wrap.hourlyList.length
                                Rectangle {
                                    required property int index
                                    readonly property var hItem: wrap.hourlyList[index]
                                    readonly property bool sel: wrap.selectedHourIdx === index
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    radius: sel ? 11 : 13
                                    Behavior on radius { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                                    color: sel ? wrap.cAccentCont : wrap.cCard
                                    border.width: 1; border.color: sel ? Qt.rgba(wrap.cAccent.r, wrap.cAccent.g, wrap.cAccent.b, 0.65) : wrap.cOutline

                                    Row {
                                        anchors.centerIn: parent; spacing: 5
                                        Text { text: hItem ? (hItem.icon || "󰖙") : ""; font.family: ThemeBackend.iconFont; font.pixelSize: 14; color: sel ? wrap.cAccent : ThemeBackend.text; anchors.verticalCenter: parent.verticalCenter }
                                        Column {
                                            Text { text: (hItem ? hItem.time : "") + " · " + (hItem && !isNaN(hItem.temp) ? Math.round(hItem.temp) + "°" : "--"); font.family: ThemeBackend.fontFamily; font.pixelSize: 10; font.weight: Font.Bold; color: ThemeBackend.text }
                                            Text { text: hItem ? (hItem.cond || "") : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 8; color: sel ? wrap.cAccent : ThemeBackend.subtext1 }
                                        }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sounds.playSfx("reusables/draggable/tick.wav", 0.55); wrap.selectedHourIdx = index; orbitBanner.dragBias = 0.0; } }
                                }
                            }
                        }

                        // Switchable Bottom Card: 5-Day Outlook <-> Upgraded Atmosphere Telemetry Deck
                        Rectangle {
                            Layout.fillWidth: true; Layout.fillHeight: true; radius: 20
                            color: wrap.cCard; border.width: 1; border.color: wrap.cOutline

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 12; spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: false
                                    Text { text: wrap.bottomMode === 0 ? "5-Day Outlook" : "Atmosphere Telemetry"; font.family: ThemeBackend.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: ThemeBackend.text }
                                    Item { Layout.fillWidth: true }
                                    Rectangle {
                                        height: 22; width: 152; radius: 11; color: wrap.cSurf1
                                        Rectangle {
                                            y: 2; width: 74; height: 18; radius: 9
                                            x: 2 + wrap.bottomMode * 74
                                            Behavior on x { SpringAnimation { spring: ExMotion.qtSpring("spatialFast"); damping: ExMotion.qtDamping("spatialFast") } }
                                            color: wrap.cAccentCont
                                        }
                                        Row {
                                            anchors.fill: parent; anchors.margins: 2
                                            Repeater {
                                                model: ["5-Day", "Atmosphere"]
                                                Item {
                                                    required property string modelData; required property int index
                                                    width: 74; height: 18
                                                    Text { anchors.centerIn: parent; text: modelData; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: wrap.bottomMode === index ? wrap.cAccent : ThemeBackend.subtext1 }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (wrap.bottomMode !== index) { Sounds.playSfx("reusables/clickbutton/click.wav", 0.7); wrap.bottomMode = index; } } }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Mode 0: 5-Day Outlook
                                ColumnLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: true; spacing: 5
                                    visible: wrap.bottomMode === 0

                                    Repeater {
                                        model: wrap.forecastList.length
                                        Rectangle {
                                            required property int index
                                            readonly property var fItem: wrap.forecastList[index]
                                            readonly property real span: Math.max(1, wrap.maxWeekTemp - wrap.minWeekTemp)
                                            readonly property real f0: fItem ? Math.max(0, (fItem.min - wrap.minWeekTemp) / span) : 0.2
                                            readonly property real f1: fItem ? Math.min(1, (fItem.max - wrap.minWeekTemp) / span) : 0.8
                                            Layout.fillWidth: true; Layout.fillHeight: true; radius: 10
                                            color: wrap.selectedDayIdx === index ? Qt.rgba(wrap.cAccent.r, wrap.cAccent.g, wrap.cAccent.b, 0.16) : Qt.rgba(wrap.cSurf1.r, wrap.cSurf1.g, wrap.cSurf1.b, 0.48)

                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 10
                                                Text { Layout.preferredWidth: 44; text: fItem ? fItem.day : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: wrap.selectedDayIdx === index ? wrap.cAccent : ThemeBackend.text }
                                                Text { Layout.preferredWidth: 18; text: fItem ? (fItem.icon || "󰖙") : ""; font.family: ThemeBackend.iconFont; font.pixelSize: 15; color: wrap.cAccent }
                                                Text { Layout.preferredWidth: 82; text: fItem ? fItem.desc : ""; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: ThemeBackend.subtext0; elide: Text.ElideRight }
                                                Rectangle {
                                                    height: 17; width: 34; radius: 8.5; color: Qt.rgba(wrap.cAccent2.r, wrap.cAccent2.g, wrap.cAccent2.b, 0.18)
                                                    Text { anchors.centerIn: parent; text: (fItem ? Math.round(fItem.pop || 0) : 0) + "%"; font.family: ThemeBackend.fontFamily; font.pixelSize: 9; font.weight: Font.Bold; color: wrap.cAccent2 }
                                                }
                                                Text { Layout.preferredWidth: 24; text: (fItem ? Math.round(fItem.min) : 0) + "°"; font.family: ThemeBackend.fontFamily; font.pixelSize: 10; color: ThemeBackend.subtext1; horizontalAlignment: Text.AlignRight }
                                                Rectangle {
                                                    Layout.fillWidth: true; height: 5; radius: 2.5; color: wrap.cSurf1
                                                    Rectangle {
                                                        x: parent.width * f0
                                                        width: Math.max(10, parent.width * (f1 - f0))
                                                        height: parent.height; radius: 2.5
                                                        gradient: Gradient {
                                                            orientation: Gradient.Horizontal
                                                            GradientStop { position: 0.0; color: wrap.cAccent2 }
                                                            GradientStop { position: 1.0; color: wrap.cAccent }
                                                        }
                                                    }
                                                }
                                                Text { Layout.preferredWidth: 26; text: (fItem ? Math.round(fItem.max) : 0) + "°"; font.family: ThemeBackend.fontFamily; font.pixelSize: 11; font.weight: Font.Bold; color: ThemeBackend.text }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Sounds.playSfx("reusables/draggable/tick.wav", 0.55); wrap.selectedDayIdx = index; wrap.selectedHourIdx = 0; } }
                                        }
                                    }
                                }

                                // Mode 1: Exact 3-Card Upgraded Atmosphere Telemetry Deck
                                MinimalWeatherAtmosphere {
                                    id: atmDeck
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    visible: wrap.bottomMode === 1
                                    vfxTime: wrap.atmTime
                                    windSpeed: wrap.curWind
                                    windUnit: SmartWeatherData.windUnit
                                    humidity: wrap.curHum
                                    temp: wrap.curTemp
                                    feelsLike: wrap.curFeels
                                    rainPop: wrap.curPop
                                    sunrise: wrap.dayObj ? wrap.dayObj.sunrise : "--:--"
                                    sunset: wrap.dayObj ? wrap.dayObj.sunset : "--:--"
                                    active: wrap.visible && wrap.running && wrap.subPage === 1 && wrap.bottomMode === 1
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
