import "../../../../theme"
import QtQuick
import QtQuick.Controls
import "../../animations"

ComboBox {
    id: combo
    width: 220
    height: 28

    property string placeholder: ""
    property var display: function (modelData) {
        return modelData.name;
    }
    signal popupOpened
    signal popupClosed

    font.family: "JetBrainsMono Nerd Font"
    font.pixelSize: 13

    contentItem: Text {
        text: combo.currentIndex >= 0 && combo.model && combo.currentIndex < combo.model.length ? combo.display(combo.model[combo.currentIndex]) : combo.placeholder
        color: Theme.text
        font: combo.font
        verticalAlignment: Text.AlignVCenter
        leftPadding: 8
        elide: Text.ElideRight
    }

    background: Rectangle {
        color: Theme.input
        radius: 7
        border.color: Theme.borderStrong
        border.width: 1
    }

    popup: Popup {
        y: combo.height + 4
        width: combo.width
        implicitHeight: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 300)
        padding: 4

        onOpened: combo.popupOpened()
        onClosed: combo.popupClosed()

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: combo.popup.visible ? combo.delegateModel : null

            ScrollIndicator.vertical: ScrollIndicator {}
        }

        background: Rectangle {
            color: Theme.input
            radius: 7
            border.color: Theme.borderStrong
            border.width: 1
        }
    }

    delegate: ItemDelegate {
        id: del
        required property var modelData
        required property int index

        width: combo.width
        contentItem: Text {
            text: combo.display(del.modelData)
            width: del.availableWidth
            color: Theme.text
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 13
            verticalAlignment: Text.AlignVCenter
            leftPadding: 8
            elide: Text.ElideRight
        }
        highlighted: combo.highlightedIndex === del.index
        background: Rectangle {
            color: del.highlighted ? Theme.border : "transparent"

            Behavior on color {
                CAnim {}
            }
        }
    }
}
