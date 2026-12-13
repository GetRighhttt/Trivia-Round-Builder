//
//  ContentView.swift
//  Trivia
//
//  Created by Stefan Bayne on 10/29/26.
//

import SwiftUI

/// Opens a quick round or keeps a custom draft while the player switches screens.
///
/// - Author: Stefan Bayne
/// - Since: 2026-10-29
struct ContentView: View {
    private enum Route: Hashable {
        case builder
        case round(TriviaSettings)
        case passAndPlay
    }

    private enum HelpSheet: String, Identifiable {
        case walkthrough
        case about

        var id: Self { self }
    }

    private let quickRound = TriviaSettings(questionCount: 10)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @StateObject private var categoryStore = CategoryStore()
    @State private var path: [Route] = []
    @State private var draft = TriviaSettings(questionCount: 10)
    @State private var countText = "10"
    @State private var builderMessage: String?
    @State private var helpSheet: HelpSheet?

    var body: some View {
        NavigationStack(path: $path) {
            GeometryReader { geometry in
                ScrollView {
                    homeContent
                        .frame(minHeight: geometry.size.height)
                }
            }
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Trivia")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .builder:
                    RoundBuilderView(
                        draft: $draft,
                        countText: $countText,
                        message: builderMessage,
                        categoryStore: categoryStore
                    ) { settings in
                        builderMessage = nil
                        path.append(.round(settings))
                    }
                case .round(let settings):
                    TriviaView(settings: settings) { message in
                        draft = settings
                        countText = String(settings.questionCount)
                        builderMessage = message
                        path = [.builder]
                    } onHome: {
                        path.removeAll()
                    }
                case .passAndPlay:
                    PassAndPlayView { path.removeAll() }
                }
            }
            .sheet(item: $helpSheet) { sheet in
                switch sheet {
                case .walkthrough:
                    WalkthroughView { helpSheet = nil }
                case .about:
                    AboutTriviaView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button { helpSheet = .walkthrough } label: {
                            Label("How to play", systemImage: "play.circle")
                        }
                        Button { helpSheet = .about } label: {
                            Label("About Trivia", systemImage: "info.circle")
                        }
                    } label: {
                        Image(systemName: "questionmark.circle")
                            .accessibilityLabel("Help")
                    }
                }
            }
        }
        .tint(TriviaTheme.highlight)
    }

    private var homeContent: some View {
        VStack(spacing: 18) {
            Button {
                path.append(.round(quickRound))
            } label: {
                quickPlayCard
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Quick Play, mixed topics")
            .accessibilityValue("\(quickRound.questionCount) questions, medium difficulty, mixed format")

            NavigationLink(value: Route.builder) {
                Label("Build a round", systemImage: "slider.horizontal.3")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            NavigationLink(value: Route.passAndPlay) {
                Label("Pass & Play", systemImage: "person.2.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(TriviaTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(TriviaTheme.rule) }
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: 520)
        .padding(24)
        .frame(maxWidth: .infinity)
    }

    private var quickPlayCard: some View {
        let card = RoundedRectangle(cornerRadius: 16)
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            : AnyLayout(HStackLayout(spacing: 16))

        return layout {
            VStack(alignment: .leading, spacing: 8) {
                Text("Quick Play")
                    .font(.subheadline.monospaced().weight(.semibold))
                    .foregroundStyle(TriviaTheme.homeAccent)
                Text("Mixed topics")
                    .triviaTitle()
                Text("\(quickRound.questionCount) questions · Medium · Mixed format")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "play.fill")
                .font(.body.weight(.semibold))
                .foregroundStyle(TriviaTheme.homeAccent)
                .frame(width: 48, height: 48)
                .background(TriviaTheme.homeAccent.opacity(0.12), in: Circle())
                .accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 160, alignment: .leading)
        .background {
            card.fill(Color.primary.opacity(0.08)).offset(x: 3, y: 3)
            card.fill(Color(uiColor: .secondarySystemGroupedBackground))
        }
        .overlay { card.strokeBorder(.primary.opacity(0.16)) }
        .contentShape(card)
    }
}

private struct RoundBuilderView: View {
    @Binding var draft: TriviaSettings
    @Binding var countText: String
    let message: String?
    @ObservedObject var categoryStore: CategoryStore
    let onStart: (TriviaSettings) -> Void

    @State private var categoryLoadID = UUID()
    @State private var showsCategories = false
    @FocusState private var isEditingCount: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var count: Int? { TriviaSettings.questionCount(from: countText) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let message {
                    Label(message, systemImage: "info.circle")
                        .font(.subheadline)
                        .triviaCard()
                }

                Button {
                    isEditingCount = false
                    showsCategories = true
                } label: {
                    settingRow("Topic", value: draft.category?.name ?? "All topics", symbol: "chevron.right")
                }
                .buttonStyle(.plain)

                if categoryStore.isLoading {
                    ProgressView("Finding topics…").font(.subheadline)
                } else if let message = categoryStore.errorMessage {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(message).font(.subheadline).foregroundStyle(.secondary)
                        Button("Retry topics") { categoryLoadID = UUID() }
                            .frame(minHeight: 44)
                    }
                }

                Menu {
                    Picker("Difficulty", selection: $draft.difficulty) {
                        ForEach(TriviaSettings.Difficulty.allCases) { level in
                            Text(level.title).tag(level)
                        }
                    }
                } label: {
                    settingRow("Difficulty", value: draft.difficulty.title, symbol: "chevron.up.chevron.down")
                }
                .buttonStyle(.plain)

                Menu {
                    Picker("Format", selection: $draft.questionType) {
                        ForEach(TriviaSettings.QuestionType.allCases) { type in
                            Text(type.title).tag(type)
                        }
                    }
                } label: {
                    settingRow("Format", value: draft.questionType.title, symbol: "chevron.up.chevron.down")
                }
                .buttonStyle(.plain)

                lengthControls
            }
            .frame(maxWidth: 520)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(TriviaTheme.background.ignoresSafeArea())
        .navigationTitle("Build a round")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { if !isEditingCount { startFooter } }
        .sheet(isPresented: $showsCategories) {
            CategoryPicker(categories: categoryStore.categories, selection: $draft.category)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isEditingCount = false }
            }
        }
        .task(id: categoryLoadID) { await categoryStore.loadCategories() }
    }

    private var lengthControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Round length")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 8))
                : AnyLayout(HStackLayout(spacing: 8))

            layout {
                ForEach([5, 10, 20], id: \.self) { preset in
                    Button {
                        countText = String(preset)
                        isEditingCount = false
                    } label: {
                        Text("\(preset)")
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(count == preset ? .white : .primary)
                            .background(
                                count == preset ? TriviaTheme.accent : TriviaTheme.background,
                                in: RoundedRectangle(cornerRadius: 9)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(preset) questions")
                    .accessibilityAddTraits(count == preset ? .isSelected : [])
                }
            }

            TextField("Custom count", text: $countText)
                .keyboardType(.numberPad)
                .focused($isEditingCount)
                .accessibilityLabel("Number of questions")
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(TriviaTheme.background, in: RoundedRectangle(cornerRadius: 9))

            Text(count == nil ? "Enter a whole number from 1 to 50." : "Custom count from 1 to 50")
                .font(.footnote)
                .foregroundStyle(count == nil ? Color(uiColor: .systemRed) : Color.secondary)
        }
        .triviaCard()
    }

    private var startFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let count {
                Text("\(count) questions · \(draft.difficulty.title) · \(draft.questionType.title)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Button {
                guard let count else { return }
                var settings = draft
                settings.questionCount = count
                onStart(settings)
            } label: {
                PrimaryButton(text: "Start round")
            }
            .buttonStyle(.plain)
            .disabled(count == nil)
        }
        .frame(maxWidth: 520)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(TriviaTheme.background)
    }

    private func settingRow(_ title: String, value: String, symbol: String) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline).foregroundStyle(.secondary)
                Text(value).font(.headline)
            }
            Spacer(minLength: 0)
            Image(systemName: symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(TriviaTheme.highlight)
                .accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .triviaCard()
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct CategoryPicker: View {
    let categories: [TriviaCategory]
    @Binding var selection: TriviaCategory?
    @State private var search = ""
    @Environment(\.dismiss) private var dismiss

    private var filtered: [TriviaCategory] {
        categories.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            List {
                categoryRow(nil)
                ForEach(filtered) { category in categoryRow(category) }
                if filtered.isEmpty && !search.isEmpty {
                    Text("No matching topics. Try another search.").foregroundStyle(.secondary)
                }
            }
            .searchable(text: $search, prompt: "Search topics")
            .navigationTitle("Pick a topic")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .tint(TriviaTheme.highlight)
        }
    }

    private func categoryRow(_ category: TriviaCategory?) -> some View {
        let isSelected = selection?.id == category?.id

        return Button {
            selection = category
            dismiss()
        } label: {
            HStack {
                Text(category?.name ?? "All topics").foregroundStyle(.primary)
                Spacer()
                if isSelected { Image(systemName: "checkmark").foregroundStyle(TriviaTheme.highlight) }
            }
            .padding(.vertical, 8)
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
