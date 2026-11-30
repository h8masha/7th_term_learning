import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root
    visible: true
    width: 650
    height: 410
    minimumWidth: 470
    minimumHeight: 300
    title: "ЛР9 — Список учебных дел"
    property int completed: 0
    property bool verified: false

    function addTask() {
        const name = taskName.text.trim()
        if (name.length === 0)
            return
        tasks.append({ "label": name, "done": false })
        taskName.clear()
    }

    function setDone(index, checked) {
        if (tasks.get(index).done === checked)
            return
        tasks.setProperty(index, "done", checked)
        completed += checked ? 1 : -1
    }

    function verifyScenario() {
        taskName.text = "   "
        addTask()
        const emptyOk = tasks.count === 0
        taskName.text = "Проверить сборку"
        addTask()
        taskName.text = "Вставить скриншоты"
        addTask()
        taskName.text = "Сверить выводы"
        addTask()
        setDone(0, true)
        verified = emptyOk && completed === 1 && tasks.count === 3
    }

    ListModel { id: tasks }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 12

        Label {
            text: "Учебные дела"
            font.pixelSize: 26
            font.bold: true
        }

        RowLayout {
            Layout.fillWidth: true
            TextField {
                id: taskName
                placeholderText: "Новая задача"
                Layout.fillWidth: true
                onAccepted: root.addTask()
            }
            Button {
                text: "Добавить"
                enabled: taskName.text.trim().length > 0
                onClicked: root.addTask()
            }
        }

        Label { text: "Выполнено %1 из %2".arg(root.completed).arg(tasks.count) }

        ProgressBar {
            Layout.fillWidth: true
            to: Math.max(1, tasks.count)
            value: root.completed
        }

        ListView {
            id: taskList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: tasks
            ScrollBar.vertical: ScrollBar {}
            delegate: CheckDelegate {
                required property int index
                required property string label
                required property bool done
                width: ListView.view.width
                text: label
                checked: done
                onToggled: root.setDone(index, checked)
            }
            Label {
                anchors.centerIn: parent
                visible: tasks.count === 0
                text: "Список пока пуст"
            }
        }
    }
}
