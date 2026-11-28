import ScreenCapKit
import SwiftUI

struct ScrollingSettingsPane: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Form {
            Section {
                Toggle("Auto-scroll by default", isOn: $settings.scrollingAutoScroll)
                Toggle("Scroll horizontally by default", isOn: $settings.scrollingHorizontal)
            } footer: {
                Text("Auto-scroll needs Accessibility permission; you're asked the first time it's used.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section {
                Picker("Scroll step", selection: $settings.scrollingStep) {
                    ForEach(AppSettings.Defaults.scrollingStepChoices, id: \.self) { Text("\($0) pt").tag($0) }
                }
                Picker("Frame rate", selection: $settings.scrollingFrameRate) {
                    ForEach(AppSettings.Defaults.scrollingFrameRateChoices, id: \.self) { Text("\($0) fps").tag($0) }
                }
                Picker("Max length", selection: $settings.scrollingMaxLength) {
                    ForEach(AppSettings.Defaults.scrollingMaxLengthChoices, id: \.self) {
                        Text("\($0.formatted()) pt").tag($0)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
