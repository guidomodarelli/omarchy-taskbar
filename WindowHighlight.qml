import QtQuick

Rectangle {
  required property bool highlighted

  visible: highlighted
  color: Qt.rgba(0.65, 0.65, 0.65, 0.38)
  radius: width / 4
}
