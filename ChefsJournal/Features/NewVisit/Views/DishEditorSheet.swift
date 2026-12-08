import SwiftUI

/// Add or edit a dish: name with suggestions, taste and value, would order again and a note.
struct DishEditorSheet: View {
    let onDone: (DishDraft) -> Void

    @StateObject private var viewModel: DishEditorViewModel
    @Environment(\.dismiss) private var dismiss

    init(context: DishEditorContext, suggestions: [String], diners: [DinerOption], onDone: @escaping (DishDraft) -> Void) {
        self.onDone = onDone
        _viewModel = StateObject(wrappedValue: DishEditorViewModel(draft: context.draft, isEditing: context.index != nil,
                                                                   suggestions: suggestions, diners: diners))
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    nameSection
                    scoresSection
                    if !viewModel.diners.isEmpty {
                        Section {
                            Picker("Ordered by", selection: $viewModel.draft.orderedByDinerID) {
                                Text("Not set").tag(UUID?.none)
                                ForEach(viewModel.diners) { diner in
                                    Text(diner.name).tag(Optional(diner.id))
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }
                    DietaryTagsSection(viewModel: viewModel)
                    Section {
                        DishPhotoControl(viewModel: viewModel)
                    } header: {
                        Text("Photo")
                    }
                    Section {
                        Toggle("Would order again", isOn: $viewModel.draft.wouldOrderAgain)
                            .tint(.journalSuccess)
                        TextField("Note (optional)", text: $viewModel.draft.note, axis: .vertical)
                    }
                }
                .journalListRow()
            }
            .scrollContentBackground(.hidden)
            .background(.journalPaper)
            .navigationTitle(viewModel.isEditing ? "Edit Dish" : "Add Dish")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .alert("Photo", isPresented: photoErrorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.photoErrorMessage ?? "")
            }
        }
        .presentationDragIndicator(.visible)
        .journalSheetBackground()
    }

    private var nameSection: some View {
        Section {
            TextField("Dish name", text: $viewModel.draft.name)
                .textInputAutocapitalization(.words)
                .accessibilityIdentifier("dishNameField")
            if !viewModel.visibleSuggestions.isEmpty {
                let flow = FlowLayout()
                flow {
                    ForEach(viewModel.visibleSuggestions, id: \.self) { name in
                        ChipView(name, kind: .selectable(isSelected: false) { viewModel.applySuggestion(name) })
                    }
                }
            }
        } header: {
            Text("Dish")
        }
    }

    private var scoresSection: some View {
        Section {
            ScoreSliderView(title: "Taste", score: $viewModel.draft.tasteScore, accessibilityIdentifier: "tasteSlider")
            ScoreSliderView(title: "Price", score: $viewModel.draft.priceScore, accessibilityIdentifier: "priceSlider")
            ScoreSliderView(title: "Quantity", score: $viewModel.draft.quantityScore,
                            accessibilityIdentifier: "quantitySlider")
        } header: {
            Text("Dish scores")
        } footer: {
            Text("Taste, price and quantity stay separate.")
        }
        .listRowBackground(Color.journalUmberSoft)
    }

    private var photoErrorBinding: Binding<Bool> {
        Binding(get: { viewModel.photoErrorMessage != nil }, set: { if !$0, viewModel.photoErrorMessage != nil { viewModel.photoErrorMessage = nil } })
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        .journalToolbarItem()
        ToolbarItem(placement: .confirmationAction) {
            Button("Done") {
                onDone(viewModel.draft)
                dismiss()
            }
            .disabled(!viewModel.canFinish)
            .accessibilityIdentifier("dishDoneButton")
        }
        .journalToolbarItem()
    }
}

#Preview("Add dish with suggestions") {
    DishEditorSheet(context: DishEditorContext(index: nil, draft: DishDraft()),
                    suggestions: ["California Roll", "Miso Soup"],
                    diners: [DinerOption(id: UUID(), name: "Me", dietaryProfile: "", isOwner: true),
                             DinerOption(id: UUID(), name: "Eliza", dietaryProfile: "Gluten intolerant", isOwner: false)],
                    onDone: { _ in })
}

#Preview("Edit dish, accessibility size") {
    DishEditorSheet(context: DishEditorContext(index: 0, draft: DishDraft(name: "California Roll", tasteScore: 7, priceScore: 9, quantityScore: 6)),
                    suggestions: [], diners: [], onDone: { _ in })
        .environment(\.dynamicTypeSize, .accessibility3)
}
