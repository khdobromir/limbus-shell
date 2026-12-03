pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Limbus.Core

Item {
    id: frame

    required property size outputSize
    required property int thickness
    required property int primaryWidth
    required property int radius
    required property int expandDuration
    required property int collapseDuration
    required property int activationDelay
    required property int collapseDelay
    required property color fill
    required property color accent
    required property color muted
    required property color outline

    property list<FrameSection> sections
    readonly property frameLayout metrics: FrameGeometry.layout(outputSize,
        thickness, thickness, thickness, primaryWidth, radius, sections.map(section => section.geometry))
    readonly property list<real> progress: sections.map(section => section.progress)
    readonly property list<rect> inputRects: metrics.inputRects(
        sections.map(section => section.contentInteractive ? section.progress : 0))
    readonly property int hoveredIndex: pointer.hovered
        ? metrics.sectionAt(pointer.point.position, inputRects) : -1
    property int targetIndex: -1
    property int explicitIndex: -1
    property bool holdTarget: false
    property int temporaryIndex: -1
    readonly property bool acceptsPresentation: explicitIndex === -1 && !holdTarget
        && (hoveredIndex === -1 || hoveredIndex === temporaryIndex || !sections[hoveredIndex].hoverOpens)
        && (targetIndex === -1 || temporaryIndex !== -1)

    onExpandDurationChanged: {
        if (targetIndex !== -1) {
            const section = sections[targetIndex];
            if (section.motion.running)
                section.setReveal(section.motion.to, expandDuration);
        }
    }

    onCollapseDurationChanged: {
        for (let index = 0; index < sections.length; ++index) {
            const section = sections[index];
            if (index !== targetIndex && section.motion.running)
                section.setReveal(0, collapseDuration);
        }
    }

    function openSection(section: FrameSection): bool {
        const index = sections.indexOf(section);
        if (index < 0 || metrics.contentBounds(index, 1).width <= 0
            || metrics.contentBounds(index, 1).height <= 0)
            return false;
        activation.stop();
        explicitIndex = index;
        if (temporaryIndex === index) {
            temporaryIndex = -1;
            section.setReveal(1, expandDuration);
        }
        setTarget(index);
        return true;
    }

    function closeSection(): void {
        explicitIndex = -1;
        setTarget(-1);
    }

    function setTarget(index: int): void {
        if (index === targetIndex)
            return;
        temporaryIndex = -1;
        moveTarget(index, 1);
    }

    function present(index: int, reveal: real): void {
        temporaryIndex = index;
        moveTarget(index, reveal);
    }

    function closeTemporary(): void {
        if (temporaryIndex !== -1)
            setTarget(-1);
    }

    function moveTarget(index: int, reveal: real): void {
        const previous = targetIndex;
        targetIndex = index;
        if (previous !== -1 && previous !== index)
            sections[previous].setReveal(0, collapseDuration);
        if (index !== -1)
            sections[index].setReveal(reveal, expandDuration);
    }

    onHoveredIndexChanged: {
        activation.stop();
        if (holdTarget || explicitIndex !== -1 || hoveredIndex === -1
            || !sections[hoveredIndex].hoverOpens)
            return;
        if (hoveredIndex === targetIndex) {
            if (temporaryIndex !== -1 && !sections[hoveredIndex].contentInteractive) {
                const index = hoveredIndex;
                closeTemporary();
                setTarget(index);
            }
            return;
        }
        if (sections[hoveredIndex].progress > 0 || activationDelay === 0)
            setTarget(hoveredIndex);
        else
            activation.start();
    }

    HoverHandler {
        id: pointer

        target: null
    }

    Timer {
        id: activation

        interval: frame.activationDelay
        onTriggered: {
            if (!frame.holdTarget && frame.explicitIndex === -1 && frame.hoveredIndex !== -1
                && frame.sections[frame.hoveredIndex].hoverOpens)
                frame.setTarget(frame.hoveredIndex);
        }
    }

    Timer {
        interval: frame.collapseDelay
        running: !frame.holdTarget && frame.explicitIndex === -1 && frame.temporaryIndex === -1
            && frame.targetIndex !== -1 && frame.hoveredIndex !== frame.targetIndex
        onTriggered: {
            if (frame.hoveredIndex !== frame.targetIndex)
                frame.setTarget(-1);
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: frame.fill
            fillRule: ShapePath.OddEvenFill
            strokeColor: frame.outline
            strokeWidth: frame.outline.a > 0 ? 1 : -1

            PathSvg { path: frame.metrics.contour(frame.progress) }
        }
    }

    Repeater {
        model: frame.sections

        Item {
            id: sectionItem

            required property int index
            required property FrameSection modelData

            readonly property bool horizontal: modelData.geometry.edge === FrameGeometry.Top
                || modelData.geometry.edge === FrameGeometry.Bottom
            readonly property rect trigger: frame.metrics.activationBounds(index)

            Rectangle {
                visible: !sectionItem.modelData.collapsedContent
                x: sectionItem.trigger.x + (sectionItem.trigger.width - width) / 2
                y: sectionItem.trigger.y + (sectionItem.trigger.height - height) / 2
                width: Math.min(sectionItem.horizontal ? 36 : 3, sectionItem.trigger.width)
                height: Math.min(sectionItem.horizontal ? 3 : 36, sectionItem.trigger.height)
                radius: 1.5
                color: frame.hoveredIndex === sectionItem.index ? frame.accent : frame.muted
                opacity: 1 - sectionItem.modelData.progress
            }

            Loader {
                readonly property rect bounds: frame.metrics.contentBounds(
                    sectionItem.index, sectionItem.modelData.progress)

                x: bounds.x
                y: bounds.y
                width: bounds.width
                height: bounds.height
                clip: true
                opacity: Math.max(0, Math.min(1,
                    (sectionItem.modelData.progress / sectionItem.modelData.contentReveal - 0.2) / 0.8))
                visible: opacity > 0 && width > 0 && height > 0
                enabled: visible && sectionItem.modelData.contentInteractive
                    && (frame.explicitIndex === -1 || frame.explicitIndex === sectionItem.index)
                active: !sectionItem.modelData.loadOnExpand || (width > 0 && height > 0
                    && sectionItem.modelData.progress > 0)
                sourceComponent: sectionItem.modelData.content
            }

            Loader {
                x: sectionItem.trigger.x
                y: sectionItem.trigger.y
                width: sectionItem.trigger.width
                height: sectionItem.trigger.height
                sourceComponent: sectionItem.modelData.collapsedContent
            }
        }
    }
}
