import QtQuick 2.0
import org.asteroidos 1.0

AsteroidApp {
    id: app
    width: 360
    height: 360
    property int stepCount: 0

    StepperBackend {
        id: backend
        onStepThresholdChanged: backend.stepThreshold = arguments[0]
        onInactivityTimeThresholdChanged: backend.inactivityTimeThreshold = arguments[0]
        onStepCountChanged: app.stepCount = backend.stepCount
    }

    Column {
        anchors.centerIn: parent
        spacing: 20
        Text {
            text: "Step Count: " + stepCount
            font.pointSize: 20
        }
        Button {
            text: "Open Settings"
            onClicked: settingsPopup.open()
        }
    }

    Popup {
        id: settingsPopup
        width: 300
        height: 200
        Settings {
            anchors.fill: parent
            stepThreshold: backend.stepThreshold
            inactivityTime: backend.inactivityTimeThreshold
            onStepThresholdChanged: backend.stepThreshold = arguments[0]
            onInactivityTimeThresholdChanged: backend.inactivityTimeThreshold = arguments[0]
        }
    }
}
