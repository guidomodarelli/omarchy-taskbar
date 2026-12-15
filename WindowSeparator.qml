import QtQuick

Item {
  required property bool vertical
  required property int barSize
  required property int gap
  required property color foreground

  implicitWidth: vertical ? barSize : gap
  implicitHeight: vertical ? gap : barSize

  Rectangle {
    anchors.centerIn: parent
    // La barra ya agrega espacio entre los dos widgets.
    anchors.horizontalCenterOffset: parent.vertical ? 0 : -Math.round(parent.gap / 4)
    anchors.verticalCenterOffset: parent.vertical ? -Math.round(parent.gap / 4) : 0
    readonly property int length: Math.round(parent.barSize * 0.55)
    width: parent.vertical ? length : 1
    height: parent.vertical ? 1 : length
    color: parent.foreground
    opacity: 0.35
  }
}
