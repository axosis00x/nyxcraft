import QtQuick

SettingsRow {
    id: entry

    required property var panel
    required property var spec
    property bool isFirst: true
    property bool isLast: true

    kind: spec.kind
    buttonLabel: spec.button || ""
    icon: spec.icon || ""
    title: spec.title
    subtitle: spec.sub ? panel.subtitleFor(spec.sub) : (spec.subtitle || "")
    first: isFirst
    last: isLast
    checked: spec.kind === "switch" ? panel.flag(spec.key) : false
    value: spec.kind === "slider" ? panel.level(spec.key) : 0
    valueText: spec.kind === "slider" ? panel.levelText(spec.key) : ""
    options: spec.kind === "swatches" ? panel.shellSettings.schema[spec.key].options : (spec.options || [])
    current: spec.kind === "segment" || spec.kind === "swatches" ? panel.choice(spec.key) : ""
    infoText: spec.kind === "info" ? panel.infoFor(spec.key) : ""

    onActivated: panel.activate(spec)
    onToggled: value => panel.setFlag(spec.key, value)
    onMoved: value => panel.setLevel(spec.key, value)
    onStepped: direction => panel.stepLevel(spec.key, direction)
    onPicked: id => panel.setChoice(spec.key, id)
}
