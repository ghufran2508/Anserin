import QtQuick
import QtQuick.Layouts
import "../../../"
import "../../../ui/expressive"
import "."

// Minimal Weather's cards under the sky on the ground: the month calendar with the picked day's events, or the three
// Atmosphere cards. The two icons at the sky's bottom left choose the view; a sideways wheel or swipe over the
// cards does too. On the flight up (page.ascentT) the cards slide out to the left.
Item {
    id: ground
    required property var page
    readonly property Item eventsCard: events
    clip: true

    property real subSlide: -page.groundView * (width + 10)
    Behavior on subSlide { SpringAnimation { spring: ExMotion.qtSpring("spatialDefault"); damping: ExMotion.qtDamping("spatialDefault") } }

    // the calendar and the picked day's events
    RowLayout {
        x: ground.subSlide
        width: ground.width
        height: ground.height
        spacing: 10
        visible: ground.subSlide > -ground.width

        Item {
            Layout.preferredWidth: 318
            Layout.fillHeight: true
            MinimalWeatherCalendar { page: ground.page; anchors.fill: parent }
            Rectangle {
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.leftMargin: 18; anchors.rightMargin: 18; height: 1
                color: ground.page.isLight ? Qt.rgba(1, 1, 1, 0.70) : Qt.rgba(1, 1, 1, 0.11)
            }
        }
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            MinimalWeatherEvents { id: events; page: ground.page; anchors.fill: parent }
            Rectangle {
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.leftMargin: 18; anchors.rightMargin: 18; height: 1
                color: ground.page.isLight ? Qt.rgba(1, 1, 1, 0.70) : Qt.rgba(1, 1, 1, 0.11)
            }
        }
    }

    // Atmosphere: wind, humidity, rain
    MinimalWeatherAtmosphere {
        x: ground.subSlide + ground.width + 10
        width: ground.width
        height: ground.height
        visible: ground.subSlide < -1
        active: ground.page.running && ground.page.visible && ground.page.ascentT < 0.5 && ground.page.groundView === 1
        windSpeed: ground.page.curWind
        windUnit: SmartWeatherData.windUnit
        windDeg: ground.page.curWindDir
        humidity: ground.page.curHum
        temp: ground.page.curTemp
        feelsLike: ground.page.curFeels
        rainPop: ground.page.curPop
        sunrise: ground.page.todayObj ? ground.page.todayObj.sunrise : "--:--"
        sunset: ground.page.todayObj ? ground.page.todayObj.sunset : "--:--"
    }

    // a sideways wheel or swipe switches the view (up and down stay with the page)
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        orientation: Qt.Horizontal
        property real acc: 0
        onWheel: (e) => {
            acc += e.angleDelta.x;
            if (Math.abs(acc) >= 120) { ground.page.setGroundView(acc < 0 ? 1 : 0); acc = 0; }
        }
    }
}
