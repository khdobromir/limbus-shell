import QtQuick
import Limbus.Core

QtObject {
    id: section

    required property string sectionId
    required property frameSection geometry
    property Component content
    property Component collapsedContent
    property bool loadOnExpand: false
    property bool hoverOpens: true
    property bool contentInteractive: true
    property real contentReveal: 1
    property real progress: 0
    property int fullDuration: 0

    objectName: sectionId

    function setReveal(target: real, duration: int): void {
        if (motion.running && motion.to === target && duration === fullDuration)
            return;
        motion.stop();
        fullDuration = duration;
        const remaining = Math.abs(target - progress);
        if (duration === 0 || remaining === 0) {
            progress = target;
            return;
        }
        motion.from = progress;
        motion.to = target;
        motion.duration = Math.max(1, Math.round(duration * remaining));
        motion.start();
    }

    readonly property NumberAnimation motion: NumberAnimation {
        target: section
        property: "progress"
        easing.type: Easing.InOutSine
    }
}
