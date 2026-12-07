import QtQuick

SmartSliderTile {
    property var app: null
    night: app ? app.night : false
    cornerRadius: app ? Math.max(10, app.cornerRadius - 2) : 16
    darkMode: app ? app.darkMode : true
    liquidGlass: app ? app.liquidGlass : false
    surface: app ? app.cTile : "#171a20"
    accent: app ? app.cAccent : "#a5c8ff"
    accent2: app ? app.cAccent2 : "#dabde2"
    textColor: app ? app.cText : "#e8ecf2"
    subColor: app ? app.cSub : "#9aa2b0"
    uiFont: app ? app.uiFont : "Noto Sans"
    iconFont: app ? app.iconFont : "Symbols Nerd Font Mono"
    active: visible
    onStepped: if (app && app.sfx) app.sfx.playTick()
    onLockedFull: if (app && app.sfx) app.sfx.playLock()
}
