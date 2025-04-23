// StepperBackend.qml
// Backend logic for step counting using QML sensors and modular state machine.
// - Handles sensor input, debounces data, and delegates step detection to StepStateMachine.
// - Exposes configurable properties for thresholds and logging.
// - Designed for separation of concerns and easy extension.
//
// Properties:
//   stepThreshold: double, sensitivity for step detection
//   inactivityTimeThreshold: int, time before lowering data rate
//   logFilePath: string, where to log errors
// Signals:
//   stepThresholdChanged, inactivityTimeThresholdChanged: notify changes from UI
// Usage:
//   Used as a singleton backend for UI and settings, with all logic decoupled from UI layer.
import QtQuick 2.0
import org.asteroidos 1.0

Item {
    id: stepCounterBackend

    // Configurable log file path
    property string logFilePath: "/tmp/stepper_error.log"

    // Exposed properties for settings, with NOTIFY signals
    property double stepThreshold: 1.5
    signal stepThresholdChanged(double newThreshold)
    property int inactivityTimeThreshold: 60
    signal inactivityTimeThresholdChanged(int newThreshold)

    // Moving average buffer for acceleration
    property var accelBuffer: []
    property int accelBufferSize: 5

    // State machine component
    StepStateMachine {
        id: stepStateMachine
        stepThreshold: stepCounterBackend.stepThreshold
        rotationThreshold: stepCounterBackend.rotationThreshold
        onStepDetected: stepCounterBackend.stepCount++
    }

    property int stepCount: 0
    property double previousAcceleration: 0.0
    property double rotationThreshold: 1.0
    property int inactivityTime: 0

    Timer {
        id: inactivityTimer
        interval: 10000 // 10 seconds
        onTriggered: {
            stepCounterBackend.inactivityTime += 10;
            if (stepCounterBackend.inactivityTime > stepCounterBackend.inactivityTimeThreshold) {
                motionSensor.dataRate = 10; // Decrease the sampling rate
                inactivityTimer.stop();
            }
        }
    }

    MotionSensor {
        id: motionSensor
        active: true
        dataRate: 50
        onErrorChanged: {
            var errorText = "MotionSensor error: " + error;
            stepCounterBackend.logError(errorText);
        }
        onReadingChanged: {
            var acceleration = Math.sqrt(Math.pow(reading.acceleration.x, 2) +
                                         Math.pow(reading.acceleration.y, 2) +
                                         Math.pow(reading.acceleration.z, 2));
            // Moving average filter
            stepCounterBackend.accelBuffer.push(acceleration);
            if (stepCounterBackend.accelBuffer.length > stepCounterBackend.accelBufferSize)
                stepCounterBackend.accelBuffer.shift();
            var avgAccel = stepCounterBackend.accelBuffer.reduce(function(a, b) { return a + b; }, 0) / stepCounterBackend.accelBuffer.length;
            // Send filtered value to state machine
            stepStateMachine.processAcceleration(avgAccel, gyroscopeSensor.reading.y, heartRateSensor.reading.bpm);
        }
    }

    GyroscopeSensor {
        id: gyroscopeSensor
        active: true
        onErrorChanged: {
            var errorText = "GyroscopeSensor error: " + error;
            stepCounterBackend.logError(errorText);
        }
    }

    HeartRateSensor {
        id: heartRateSensor
        active: true
        onErrorChanged: {
            var errorText = "HeartRateSensor error: " + error;
            stepCounterBackend.logError(errorText);
        }
    }

    PressureSensor {
        id: pressureSensor
        active: true
        onErrorChanged: {
            var errorText = "PressureSensor error: " + error;
            stepCounterBackend.logError(errorText);
        }
    }

    Settings {
        id: settings
        onErrorChanged: {
            var errorText = "Settings error: " + error;
            stepCounterBackend.logError(errorText);
        }
    }

    // Listen for threshold changes from settings
    Connections {
        target: settings
        onStepThresholdChanged: stepCounterBackend.stepThresholdChanged(arguments[0])
        onInactivityTimeThresholdChanged: stepCounterBackend.inactivityTimeThresholdChanged(arguments[0])
    }

    // Replace direct error logging with configurable path
    function logError(errorText) {
        try {
            Qt.appendToFile(logFilePath, errorText + "\n");
        } catch (e) {
            console.error(errorText);
        }
    }

    Component.onDestruction: {
        // Save step count to settings
        settings.stepCount = stepCounterBackend.stepCount;
    }

    Component.onCompleted: {
        // Load step count from settings
        stepCounterBackend.stepCount = settings.stepCount;
    }
}
