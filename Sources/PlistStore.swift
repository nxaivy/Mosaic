import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct PlistEntry: Identifiable {
    let key: String
    let value: Any

    var id: String { key }

    var typeName: String {
        if value is String { return "String" }
        if value is Data { return "Data" }
        if value is Date { return "Date" }
        if let number = value as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() { return "Boolean" }
            return String(cString: number.objCType) == "d" ? "Number" : "Integer"
        }
        if value is [String: Any] { return "Dictionary" }
        if value is [Any] { return "Array" }
        return "Value"
    }

    var displayValue: String {
        if let string = value as? String { return string }
        if let number = value as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return number.boolValue ? "true" : "false"
            }
            return number.stringValue
        }
        if let data = value as? Data { return "\(data.count) bytes" }
        if let date = value as? Date { return date.formatted(date: .abbreviated, time: .shortened) }
        if let dictionary = value as? [String: Any] { return "\(dictionary.count) items" }
        if let array = value as? [Any] { return "\(array.count) items" }
        return String(describing: value)
    }
}

@MainActor
final class PlistStore: ObservableObject {
    @Published private(set) var entries: [PlistEntry] = []
    @Published private(set) var sourceName: String?
    @Published var errorMessage: String?

    private var root: [String: Any] = [:]

    var hasDocument: Bool { sourceName != nil }

    func load(from url: URL) {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer {
            if didAccess { url.stopAccessingSecurityScopedResource() }
        }

        do {
            let data = try Data(contentsOf: url)
            let object = try PropertyListSerialization.propertyList(
                from: data,
                options: [],
                format: nil
            )
            guard let dictionary = object as? [String: Any] else {
                throw PlistError.rootMustBeDictionary
            }
            root = dictionary
            sourceName = url.lastPathComponent
            refreshEntries()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func update(key: String, value: String) {
        guard let original = root[key] else { return }

        if original is String {
            root[key] = value
        } else if let number = original as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                root[key] = (value as NSString).boolValue
            } else if String(cString: number.objCType) == "d" {
                guard let parsed = Double(value) else {
                    errorMessage = "Enter a valid number."
                    return
                }
                root[key] = parsed
            } else {
                guard let parsed = Int64(value) else {
                    errorMessage = "Enter a valid whole number."
                    return
                }
                root[key] = parsed
            }
        } else {
            errorMessage = "This value type is read-only in this version."
            return
        }

        refreshEntries()
        errorMessage = nil
    }

    func exportData() throws -> Data {
        try PropertyListSerialization.data(
            fromPropertyList: root,
            format: .xml,
            options: 0
        )
    }

    private func refreshEntries() {
        entries = root.keys.sorted().compactMap { key in
            guard let value = root[key] else { return nil }
            return PlistEntry(key: key, value: value)
        }
    }
}

enum PlistError: LocalizedError {
    case rootMustBeDictionary

    var errorDescription: String? {
        "The selected property list must contain a top-level dictionary."
    }
}

import CoreFoundation

struct PlistExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.propertyList] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
