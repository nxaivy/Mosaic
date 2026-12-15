import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var store: PlistStore
    @State private var selectedEntry: PlistEntry?
    @State private var searchText = ""
    @State private var showingImporter = false
    @State private var showingExporter = false
    @State private var exportDocument: PlistExportDocument?
    @State private var exportError: String?

    private var filteredEntries: [PlistEntry] {
        guard !searchText.isEmpty else { return store.entries }
        return store.entries.filter {
            $0.key.localizedCaseInsensitiveContains(searchText) ||
            $0.displayValue.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        TabView {
            NavigationStack {
                browser
            }
            .tabItem {
                Label("Browse", systemImage: "square.grid.2x2")
            }

            NavigationStack {
                PresetsView()
            }
            .tabItem {
                Label("Presets", systemImage: "slider.horizontal.3")
            }

            NavigationStack {
                AboutView()
            }
            .tabItem {
                Label("About", systemImage: "info.circle")
            }
        }
        .tint(.white)
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.propertyList],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first { store.load(from: url) }
            case .failure(let error):
                store.errorMessage = error.localizedDescription
            }
        }
        .fileExporter(
            isPresented: $showingExporter,
            document: exportDocument,
            contentType: .propertyList,
            defaultFilename: "MobileGestalt"
        ) { result in
            if case .failure(let error) = result {
                exportError = error.localizedDescription
            }
        }
        .sheet(item: $selectedEntry) { entry in
            EntryEditor(entry: entry) { newValue in
                store.update(key: entry.key, value: newValue)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .alert("Mosaic", isPresented: Binding(
            get: { store.errorMessage != nil || exportError != nil },
            set: { if !$0 { store.errorMessage = nil; exportError = nil } }
        )) {
            Button("OK", role: .cancel) {
                store.errorMessage = nil
                exportError = nil
            }
        } message: {
            Text(store.errorMessage ?? exportError ?? "")
        }
    }

    private var browser: some View {
        Group {
            if store.hasDocument {
                List(filteredEntries) { entry in
                    Button {
                        selectedEntry = entry
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(entry.key)
                                .font(.system(.body, design: .rounded, weight: .medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            HStack(spacing: 8) {
                                Text(entry.displayValue)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text(entry.typeName.uppercased())
                                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.plain)
                .searchable(text: $searchText, prompt: "Search keys and values")
            } else {
                ContentUnavailableView {
                    Label("No configuration loaded", systemImage: "square.stack.3d.up")
                } description: {
                    Text("Import a MobileGestalt property list to browse and edit its values.")
                } actions: {
                    Button("Import Property List") {
                        showingImporter = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.white)
                    .foregroundStyle(.black)
                }
            }
        }
        .navigationTitle("Mosaic")
        .toolbar {
            if store.hasDocument {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingImporter = true
                    } label: {
                        Image(systemName: "folder")
                    }
                    .accessibilityLabel("Open another file")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        do {
                            exportDocument = PlistExportDocument(data: try store.exportData())
                            showingExporter = true
                        } catch {
                            exportError = error.localizedDescription
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Export property list")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let name = store.sourceName {
                HStack(spacing: 8) {
                    Image(systemName: "doc.text")
                    Text(name).lineLimit(1)
                    Spacer()
                    Text("\(store.entries.count) KEYS")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(.bar)
            }
        }
    }
}

struct EntryEditor: View {
    let entry: PlistEntry
    let onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var value: String

    init(entry: PlistEntry, onSave: @escaping (String) -> Void) {
        self.entry = entry
        self.onSave = onSave
        _value = State(initialValue: entry.displayValue)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("KEY") {
                    Text(entry.key)
                        .textSelection(.enabled)
                }
                Section("VALUE") {
                    TextField("Value", text: $value, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    LabeledContent("Type", value: entry.typeName)
                }
                if !["String", "Integer", "Number", "Boolean"].contains(entry.typeName) {
                    Text("This value type is view-only.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Edit Value")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(value)
                        dismiss()
                    }
                    .disabled(!["String", "Integer", "Number", "Boolean"].contains(entry.typeName))
                }
            }
        }
    }
}

private struct PresetsView: View {
    var body: some View {
        ContentUnavailableView(
            "Presets are coming",
            systemImage: "slider.horizontal.3",
            description: Text("Curated configuration presets will live here.")
        )
        .navigationTitle("Presets")
    }
}

private struct AboutView: View {
    var body: some View {
        List {
            Section {
                LabeledContent("Version", value: "1.0.0")
                LabeledContent("Minimum iOS", value: "27.0")
                LabeledContent("Build", value: "Mosaic")
            }
            Section("ABOUT") {
                Text("Mosaic is a local property-list editor. It works with files you explicitly import and exports your edited configuration.")
                    .foregroundStyle(.secondary)
            }
            Section {
                Label("No analytics", systemImage: "hand.raised")
                Label("Local file processing", systemImage: "iphone")
            }
        }
        .navigationTitle("About")
    }
}
