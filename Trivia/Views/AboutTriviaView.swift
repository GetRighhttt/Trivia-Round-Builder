//
//  AboutTriviaView.swift
//  Trivia
//
//  Created by Stefan Bayne on 12/9/26.
//

import SwiftUI

struct AboutTriviaView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Credits") {
                    Text("Live trivia questions come from Open Trivia DB under the Creative Commons Attribution-ShareAlike 4.0 license.")
                    Text("Bangers by the Bangers Project Authors is bundled under the SIL Open Font License 1.1.")
                    Link("Open Trivia DB", destination: URL(string: "https://opentdb.com/")!)
                    Link("CC BY-SA 4.0 license", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/")!)
                }

                Section("Privacy") {
                    NavigationLink("Privacy policy") { TriviaPrivacyView() }
                }

                Section("Support") {
                    Text("Live rounds need an internet connection. If a round fails to load, check your connection and try again. If there are too few questions, choose a smaller round or change your filters.")
                    Link("Support page", destination: URL(string: "https://github.com/GetRighhttt/TriviaGame/blob/master/docs/support.md")!)
                }
            }
            .navigationTitle("About Trivia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct TriviaPrivacyView: View {
    var body: some View {
        List {
            Section("On your device") {
                Text("Trivia runs without accounts, ads, or analytics. Questions, answers, and scores are kept in memory for the current round.")
            }

            Section("Live questions") {
                Text("Trivia sends your round settings to Open Trivia DB over HTTPS to load matching questions. Open Trivia DB receives your IP address with the request and uses it to limit how often it receives requests.")
                Link("Open Trivia DB API information", destination: URL(string: "https://opentdb.com/api_config.php")!)
            }

            Link("Read the full privacy policy", destination: URL(string: "https://github.com/GetRighhttt/TriviaGame/blob/master/docs/privacy-policy.md")!)
        }
        .navigationTitle("Privacy policy")
        .navigationBarTitleDisplayMode(.inline)
    }
}
