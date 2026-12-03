pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

Item {
    id: glyph

    required property string name
    required property color ink
    implicitWidth: 18
    implicitHeight: 18
    Accessible.ignored: true

    Shape {
        anchors.centerIn: parent
        width: 24
        height: 24
        scale: Math.min(glyph.width, glyph.height) / 24
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: glyph.ink
            strokeWidth: 1.8
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg {
                path: {
                    switch (glyph.name) {
                    case "menu": return "M4 6H20 M4 12H20 M4 18H20";
                    case "launcher": return "M5 9L12 16L19 9";
                    case "close": return "M6 6L18 18 M6 18L18 6";
                    case "window": return "M4 5H20V19H4Z M4 9H20";
                    case "move": return "M7 17L17 7 M10 7H17V14";
                    case "tray": return "M3 5H21V19H3Z M7 12H8 M12 12H13 M17 12H18";
                    case "keyboard": return "M2 6H22V18H2Z M6 10H7 M11 10H12 M16 10H17 M7 14H17";
                    case "weather": return "M7 18A4 4 0 0 1 7 10A5 5 0 0 1 16.8 9A4.5 4.5 0 1 1 17.5 18Z";
                    case "network": return "M3 8Q12 1 21 8 M6 12Q12 7 18 12 M9 16Q12 13 15 16 M12 20H12.1";
                    case "network-off": return "M3 8L6 6 M10 5Q17 4 21 8 M7 12L9 11 M9 16L12 15 M12 20H12.1 M3 3L21 21";
                    case "wired": return "M4 4H20V16H4Z M12 16V20 M8 20H16 M8 10H16";
                    case "bluetooth": return "M6 6L17 17L12 21V3L17 7L6 18";
                    case "volume": return "M3 9H7L12 5V19L7 15H3Z M15 9Q18 12 15 15 M18 6Q23 12 18 18";
                    case "mute": return "M3 9H7L12 5V19L7 15H3Z M16 9L21 15 M16 15L21 9";
                    case "mic": return "M9 5A3 3 0 0 1 15 5V12A3 3 0 0 1 9 12Z M6 11V12A6 6 0 0 0 18 12V11 M12 18V22";
                    case "mic-off": return "M9 6V5A3 3 0 0 1 15 5V12 M6 11V12A6 6 0 0 0 16 16 M12 18V22 M3 3L21 21";
                    case "brightness": return "M16 12A4 4 0 1 1 8 12A4 4 0 1 1 16 12Z M12 2V4 M12 20V22 M2 12H4 M20 12H22 M5 5L6 6 M18 18L19 19 M5 19L6 18 M18 6L19 5";
                    case "battery": return "M2 7H19V17H2Z M22 10V14 M5 10V14";
                    case "charging": return "M2 7H19V17H2Z M22 10V14 M11 8L8 12H13L10 16";
                    case "power": return "M12 2V11 M6 5A8 8 0 1 0 18 5";
                    case "media": return "M9 17V5L20 3V15 M9 17A3 2 0 1 1 3 17A3 2 0 1 1 9 17Z M20 15A3 2 0 1 1 14 15A3 2 0 1 1 20 15Z";
                    case "play": return "M7 4L20 12L7 20Z";
                    case "pause": return "M9 5V19 M15 5V19";
                    case "previous": return "M6 5V19 M19 5L8 12L19 19Z";
                    case "next": return "M18 5V19 M5 5L16 12L5 19Z";
                    case "bell": return "M5 10A7 7 0 0 1 19 10V14L21 17H3L5 14Z M10 21H14";
                    case "bell-off": return "M9 4A7 7 0 0 1 19 10V12 M5 9V14L3 17H17 M10 21H14 M3 3L21 21";
                    default: return "";
                    }
                }
            }
        }
    }
}
