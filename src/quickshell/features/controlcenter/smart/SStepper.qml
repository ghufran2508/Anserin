import QtQuick

SmartStepperTile {
    property var app: null
    night: app ? app.night : false
    cornerRadius: app ? Math.max(10, app.cornerRadius - 2) : 16
    darkMode: app ? app.darkMode : true
    liquidGlass: app ? app.liquidGlass : false
    surface: app ? app.cTile : "#171a20"
    surfaceHover: app ? app.cTileHov : "#222630"
    accent: app ? app.cAccent : "#a5c8ff"
    textColor: app ? app.cText : "#e8ecf2"
    subColor: app ? app.cSub : "#9aa2b0"
    uiFont: app ? app.uiFont : "Noto Sans"
    iconFont: app ? app.iconFont : "Symbols Nerd Font Mono"
}
