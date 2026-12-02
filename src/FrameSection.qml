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
    property real progress: 0

    objectName: sectionId

    function setExpanded(expanded: bool, duration: int): void {
        motion.stop();
        const target = expanded ? 1 : 0;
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
