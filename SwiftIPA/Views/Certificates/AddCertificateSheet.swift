import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct AddCertificateSheet: View {
    @State private var name = ""
    @State private var password = ""
    @State private var p12URL: URL?
    @State private var provisionURL: URL?
    @State private var p12Name: String?
    @State private var provisionName: String?
    @State private var stagedFolder: URL?
    @State private var showingP12Picker = false
    @State private var showingProvisionPicker = false
    @State private var isImporting = false
    @State private var errorMessage: String?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .autocorrectionDisabled()
                } header: {
                    Text("Certificate Name")
                }

                Section {
                    filePickerRow(title: SILanguage.text("Certificate (.p12)"), selectedName: p12Name) {
                        showingP12Picker = true
                    }
                    filePickerRow(title: SILanguage.text("Provisioning Profile (.mobileprovision)"), selectedName: provisionName) {
                        showingProvisionPicker = true
                    }
                    SecureField("P12 Password", text: $password)
                } header: {
                    Text("Files")
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(SIColor.danger).font(SIFont.caption)
                    }
                }
            }
            .disabled(isImporting)
            .siScreen()
            .presentationDragIndicator(.visible)
            .navigationTitle("Add Certificate")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.disabled(isImporting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        addCertificate()
                    } label: {
                        if isImporting { ProgressView() } else { Text("Add") }
                    }
                    .disabled(!canAdd || isImporting)
                }
            }
            .sheet(isPresented: $showingP12Picker) {
                DocumentPickerView(contentTypes: [.data, .item], allowsMultipleSelection: false) { urls in
                    if let first = urls.first { stage(first, kind: .p12) }
                }
            }
            .sheet(isPresented: $showingProvisionPicker) {
                DocumentPickerView(contentTypes: [.data, .item], allowsMultipleSelection: false) { urls in
                    if let first = urls.first { stage(first, kind: .profile) }
                }
            }
        }
        .interactiveDismissDisabled(isImporting)
        .onDisappear {
            if !isImporting { purgeStagedFiles() }
        }
    }

    private var canAdd: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && p12URL != nil && provisionURL != nil
    }

    private func filePickerRow(title: String, selectedName: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).foregroundStyle(SIColor.textPrimary)
                Spacer()
                Text(selectedName ?? SILanguage.text("Choose…"))
                    .foregroundStyle(SIColor.textSecondary)
                    .lineLimit(1)
            }
        }
    }

    private func addCertificate() {
        guard let p12URL, let provisionURL else { return }
        isImporting = true
        errorMessage = nil

        Task {
            do {
                _ = try await CertificateStore.shared.addCertificate(
                    name: name,
                    p12SourceURL: p12URL,
                    provisionSourceURL: provisionURL,
                    password: password
                )
                await MainActor.run {
                    purgeStagedFiles()
                    password = ""
                    isImporting = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isImporting = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private enum StagedKind: String {
        case p12
        case profile = "mobileprovision"
    }

    private enum TransferError: LocalizedError {
        case wrongType, unavailable, tooLarge, empty

        var errorDescription: String? {
            switch self {
            case .wrongType: return SILanguage.text("Choose the matching .p12 or .mobileprovision file.")
            case .unavailable: return SILanguage.text("SwiftIPA could not read the selected file. Save a local copy in Files and try again.")
            case .tooLarge: return SILanguage.text("The selected certificate or provisioning profile is larger than 4 MiB.")
            case .empty: return SILanguage.text("The selected file is empty.")
            }
        }
    }

    private func stage(_ source: URL, kind: StagedKind) {
        errorMessage = nil
        do {
            guard source.pathExtension.lowercased() == kind.rawValue else { throw TransferError.wrongType }
            let files = FileManager.default
            let folder = stagedFolder ?? files.temporaryDirectory.appendingPathComponent(
                "SwiftIPA-certificate-import-" + UUID().uuidString, isDirectory: true
            )
            try files.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [
                .protectionKey: FileProtectionType.complete,
                .posixPermissions: 0o700
            ])
            stagedFolder = folder
            let target = folder.appendingPathComponent(UUID().uuidString).appendingPathExtension(kind.rawValue)
            let hasScope = source.startAccessingSecurityScopedResource()
            defer { if hasScope { source.stopAccessingSecurityScopedResource() } }

            // Read and save synchronously inside the picker callback, before it gives
            // up access to the first provider file or the user opens the second picker.
            var coordinationError: NSError?
            var saved: Result<Void, Error>?
            NSFileCoordinator(filePresenter: nil).coordinate(
                readingItemAt: source, options: [], error: &coordinationError
            ) { readable in
                saved = Result {
                    let handle = try FileHandle(forReadingFrom: readable)
                    defer { try? handle.close() }
                    let maxBytes = 4 * 1024 * 1024
                    guard let data = try handle.read(upToCount: maxBytes + 1), !data.isEmpty else {
                        throw TransferError.empty
                    }
                    guard data.count <= maxBytes else { throw TransferError.tooLarge }
                    try data.write(to: target, options: [.atomic, .completeFileProtection])
                }
            }
            if let coordinationError { throw coordinationError }
            guard let saved else { throw TransferError.unavailable }
            try saved.get()

            switch kind {
            case .p12:
                if let p12URL { try? files.removeItem(at: p12URL) }
                p12URL = target
                p12Name = source.lastPathComponent
            case .profile:
                if let provisionURL { try? files.removeItem(at: provisionURL) }
                provisionURL = target
                provisionName = source.lastPathComponent
            }
        } catch let error as TransferError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = TransferError.unavailable.localizedDescription
        }
    }

    private func purgeStagedFiles() {
        if let stagedFolder { try? FileManager.default.removeItem(at: stagedFolder) }
        stagedFolder = nil
        p12URL = nil
        provisionURL = nil
        p12Name = nil
        provisionName = nil
    }
}
