import SwiftUI
import UIKit

/// Turns the daily check-ins on or off, and sets when they arrive.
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
                    timesSection
                }
            }
            .onDisappear { checkIns.sortTimes() }
            .navigationTitle("Check-Ins")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var timesSection: some View {
        @Bindable var checkIns = checkIns
        return Section {
            ForEach($checkIns.times) { $time in
                DatePicker(
                    time.partOfDay.title,
                    selection: $time.date,
                    displayedComponents: .hourAndMinute
                )
                // The switch above turns off the last one.
                .deleteDisabled(checkIns.times.count == 1)
            }
            .onDelete { checkIns.times.remove(atOffsets: $0) }

            Button("Add a Time", systemImage: "plus") { checkIns.addTime() }
                .disabled(checkIns.times.count >= CheckIns.maximumCount)
        } header: {
            Text("Every Day")
        } footer: {
            Text("Tap a time to change it, or swipe left to remove it. You can have up to \(CheckIns.maximumCount) a day.")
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

private extension CheckIns.PartOfDay {
    var title: LocalizedStringKey {
        switch self {
        case .morning: "Morning"
        case .afternoon: "Afternoon"
        case .evening: "Evening"
        }
    }
}

private extension CheckIns.Time {
    /// Today at this time, for the time picker.
    var date: Date {
        get { Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            hour = parts.hour ?? hour
            minute = parts.minute ?? minute
        }
    }
}

#Preview {
    CheckInSettingsView()
        .environment(CheckIns())
}
