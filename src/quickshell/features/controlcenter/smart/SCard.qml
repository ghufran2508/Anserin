import QtQuick

SmartCard {
    property var app: null
    night: app ? app.night : false
    cornerRadius: app ? app.cornerRadius : 18
    darkMode: app ? app.darkMode : true
    liquidGlass: app ? app.liquidGlass : false
    surface: app ? app.cCard : "#12151b"
    accent: app ? app.cAccent : "#a5c8ff"
    textColor: app ? app.cText : "#e8ecf2"
    subColor: app ? app.cSub : "#8f98a6"
    uiFont: app ? app.uiFont : "Noto Sans"
    iconFont: app ? app.iconFont : "Symbols Nerd Font Mono"
}
