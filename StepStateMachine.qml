// StepStateMachine.qml
// QML component encapsulating the step detection state machine logic.
// API:
//   Properties:
//     stepThreshold (double): Sensitivity for detecting a step
//     rotationThreshold (double): Gyroscope threshold to filter steps
//   Signal:
//     stepDetected(): Emitted when a valid step is detected
//   Method:
//     processAcceleration(accel, gyroY, bpm): Call with filtered sensor data
// Usage:
//   Used by StepperBackend to modularize and abstract step detection logic.
import QtQuick 2.0

Item {
    // Thresholds for step and rotation
    property double stepThreshold: 1.5 // Sensitivity for step detection
    property double rotationThreshold: 1.0 // Gyro threshold

    // Internal state
    property string state: "Idle"

    // Signal emitted when a step is detected
    signal stepDetected()

    // Call this function with filtered acceleration, gyro, and heart rate
    function processAcceleration(acceleration, gyroY, bpm) {
        // State machine for step detection
        switch (state) {
        case "Idle": // Waiting for a possible step
            if (acceleration > stepThreshold) state = "StepStarted";
            break;
        case "StepStarted": // Possible step detected, look for downward movement
            if (acceleration < -stepThreshold) state = "StepFinished";
            break;
        case "StepFinished": // Confirm step by returning above threshold
            if (acceleration > -stepThreshold) {
                state = "Idle";
                // Only count step if rotation and heart rate are within expected range
                if ((gyroY === undefined || Math.abs(gyroY) < rotationThreshold) &&
                    (bpm === undefined || bpm > 100)) {
                    stepDetected(); // Step detected!
                }
            }
            break;
        }
    }
}
