import SwiftUI
import UIKit

/// Turns the daily check-ins on or off.
struct CheckInSettingsView: View {
    @Environment(CheckIns.self) private var checkIns
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Daily Check-Ins", isOn: isOn)
                        .disabled(checkIns.isBlocked)
                } footer: {
                    Text("Hagemashi asks how you're feeling, or if you'd like to add something to My Collection.")
                }

                if checkIns.isBlocked {
                    Section {
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                openURL(url)
                            }
                        }
                    } footer: {
                        Text("Notifications are turned off for Hagemashi. Allow them in Settings to get check-ins.")
                    }
                } else if checkIns.isEnabled {
                    Section("Every Day") {
                        ForEach(CheckIns.daily) { checkIn in
                            if let time = Calendar.current.date(from: checkIn.timeOfDay) {
                                Text(time, format: .dateTime.hour().minute())
                            }
                        }
                    }
                }
            }
            .navigationTitle("Check-Ins")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var isOn: Binding<Bool> {
        Binding {
            checkIns.isEnabled && !checkIns.isBlocked
        } set: { newValue in
            if newValue {
                Task { await checkIns.turnOn() }
            } else {
                checkIns.turnOff()
            }
        }
    }
}

#Preview {
    CheckInSettingsView()
        .environment(CheckIns())
}
