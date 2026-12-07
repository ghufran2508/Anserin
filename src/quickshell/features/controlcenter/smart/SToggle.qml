import QtQuick

SmartGeoToggleTile {
    property var app: null
    night: app ? app.night : false
    cornerRadius: app ? Math.max(10, app.cornerRadius - 2) : 16
    darkMode: app ? app.darkMode : true
    liquidGlass: app ? app.liquidGlass : false
    surface: app ? app.cTile : "#171a20"
    surfaceHover: app ? app.cTileHov : "#1f232b"
    accent: app ? app.cAccent : "#a5c8ff"
    accent2: app ? app.cAccent2 : "#dabde2"
    inkAccent: app ? app.cOnAccent : "#0c0e13"
    textColor: app ? app.cText : "#e8ecf2"
    subColor: app ? app.cSub : "#9aa2b0"
    uiFont: app ? app.uiFont : "Noto Sans"
    iconFont: app ? app.iconFont : "Symbols Nerd Font Mono"
}
