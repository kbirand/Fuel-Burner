//
//  ContentView.swift
//  Fuel Burner
//
//  Created by Koray Birand on 15/11/2025.
//

import SwiftUI
import CoreData
import UniformTypeIdentifiers
import LocalAuthentication
import UIKit

struct ContentView: View {
    @Environment(\.managedObjectContext) private var context
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \FuelEntry.date, ascending: false)],
        animation: .default
    ) private var entries: FetchedResults<FuelEntry>

    @State private var litersInput: String = ""
    @State private var odometerInput: String = ""
    @State private var date: Date = Date()
    @State private var editingEntry: FuelEntry?
    @State private var editLitersInput: String = ""
    @State private var editOdometerInput: String = ""
    @State private var editDate: Date = Date()
    @State private var filterEnabled: Bool = false
    @State private var filterStartDate: Date = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    @State private var filterEndDate: Date = Date()
    @AppStorage("unitPreference") private var unitPreferenceRaw: String = UnitPreference.lPer100km.rawValue
    @State private var showSettings: Bool = false
    @State private var exportDocument: CSVDocument? = nil
    @State private var showingExporter: Bool = false
    @State private var showingImporter: Bool = false
    @State private var showingResetError: Bool = false
    @State private var resetErrorMessage: String = ""
    @FocusState private var inputFocus: InputField?
    @FocusState private var editFocus: EditField?
    @State private var showDeleteConfirm: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // Custom top bar: centered title with trailing gear
                ZStack {
                    Text("Fuel Burner")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    HStack {
                        Spacer()
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape.fill")
                                .imageScale(.medium)
                                .padding(8)
                        }
                        .accessibilityLabel("Settings")
                    }
                }
                // Header: Overall consumption
                VStack(spacing: 8) {
                    Text("Overall Consumption")
                        .font(.caption)
                        .tracking(0.3)
                        .foregroundColor(.white.opacity(0.9))
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(displayValue)
                            .font(.system(size: 84, weight: .thin, design: .rounded))
                            .foregroundColor(.white)
                            .contentTransition(.numericText())
                        Text(unitLabel)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.white.opacity(0.92))
                    }
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(LinearGradient(colors: [.red, .red], startPoint: .topLeading, endPoint: .bottomTrailing))
                )
                .shadow(color: Color.black.opacity(0.15), radius: 12, y: 6)

                

                // Filter Card
                VStack(spacing: 12) {
                    Toggle(isOn: $filterEnabled) {
                        Text("Filter by Date Range")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                    .tint(.indigo)

                    if filterEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Start Date")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            DatePicker("Start", selection: $filterStartDate, displayedComponents: .date)
                                .labelsHidden()
                                .datePickerStyle(.compact)
                            Text("End Date")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            DatePicker("End", selection: $filterEndDate, displayedComponents: .date)
                                .labelsHidden()
                                .datePickerStyle(.compact)

                            HStack {
                                Spacer()
                                Button("Clear Filter") {
                                    filterEnabled = false
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }
                }
                .padding(14)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .onChange(of: filterStartDate) { old, new in
                    if new > filterEndDate { filterEndDate = new }
                }
                .onChange(of: filterEndDate) { old, new in
                    if new < filterStartDate { filterStartDate = new }
                }

                // Input Card
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading) {
                            Text("Liters")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextField("e.g. 45.3", text: $litersInput)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                                .focused($inputFocus, equals: .liters)
                                .submitLabel(.done)
                                .onSubmit { inputFocus = nil; dismissKeyboard() }
                        }
                        VStack(alignment: .leading) {
                            Text("Odometer (km)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextField("e.g. 123456", text: $odometerInput)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                                .focused($inputFocus, equals: .odometer)
                                .submitLabel(.done)
                                .onSubmit { inputFocus = nil; dismissKeyboard() }
                        }
                    }
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button(action: addEntry) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add Entry")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canSave)
                }
                .padding(14)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                // Entries header aligned with page padding
                Text("Entries")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)

                // List of entries
                List {
                    ForEach(displayedEntries) { entry in
                        HStack {
                            VStack(alignment: .leading) {
                                Text("\(entry.liters, specifier: "%.2f") L")
                                    .font(.headline)
                                Text(entry.date, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(entry.odometerKm, specifier: "%.0f") km")
                                .font(.subheadline)
                        }
                        .listRowSeparator(.automatic)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button("Edit") { beginEditing(entry) }.tint(.indigo)
                        }
                    }
                    .onDelete(perform: deleteEntries)
                }
                .listStyle(.plain)
                .scrollDismissesKeyboard(.immediately)
                .scrollContentBackground(.hidden)
                .contentMargins(.horizontal, 0)
                .listRowInsets(EdgeInsets(top: 10, leading: 0, bottom: 10, trailing: 0))
            }
            .padding()
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .contentShape(Rectangle())
            .onTapGesture { inputFocus = nil; editFocus = nil; dismissKeyboard() }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { inputFocus = nil; dismissKeyboard() }
            }
        }
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(Color(.systemBackground), for: .navigationBar)
        .sheet(item: $editingEntry, onDismiss: { editingEntry = nil }) { _ in
            NavigationStack {
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading) {
                            Text("Liters").font(.caption).foregroundStyle(.secondary)
                            TextField("e.g. 45.3", text: $editLitersInput)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                                .focused($editFocus, equals: .liters)
                        }
                        VStack(alignment: .leading) {
                            Text("Odometer (km)").font(.caption).foregroundStyle(.secondary)
                            TextField("e.g. 123456", text: $editOdometerInput)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                                .focused($editFocus, equals: .odometer)
                        }
                    }
                    DatePicker("Date", selection: $editDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button { saveEditing() } label: {
                        HStack { Image(systemName: "checkmark.circle.fill"); Text("Save Changes").fontWeight(.semibold) }
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canSaveEdit)

                    Divider().padding(.vertical, 4)

                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("Delete Entry")
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding()
                .navigationTitle("Edit Entry")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { editingEntry = nil } }
                    ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { editFocus = nil; dismissKeyboard() } }
                }
                .onAppear {
                    if let entry = editingEntry {
                        if editLitersInput.isEmpty { editLitersInput = String(format: "%g", entry.liters) }
                        if editOdometerInput.isEmpty { editOdometerInput = String(format: "%g", entry.odometerKm) }
                        editDate = entry.date
                    }
                }
                .alert("Delete this entry?", isPresented: $showDeleteConfirm) {
                    Button("Delete", role: .destructive) { deleteEditingEntry() }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This action cannot be undone.")
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(unitPreferenceRaw: $unitPreferenceRaw,
                         exportAction: {
                             showSettings = false
                             DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                 prepareExport()
                             }
                         },
                         importAction: {
                             showSettings = false
                             DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                 showingImporter = true
                             }
                         },
                         resetAction: { resetApp() })
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .fileExporter(isPresented: $showingExporter, document: exportDocument, contentType: .commaSeparatedText, defaultFilename: "FuelBurnerBackup.csv") { _ in exportDocument = nil }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.commaSeparatedText, .plainText]) { result in
            if case let .success(url) = result { importFromURL(url) }
        }
        .alert("Reset Failed", isPresented: $showingResetError) { Button("OK", role: .cancel) {} } message: { Text(resetErrorMessage) }
    }

    private var canSave: Bool {
        guard let liters = Double(litersInput.replacingOccurrences(of: ",", with: ".")), liters > 0,
              let odo = Double(odometerInput.replacingOccurrences(of: ",", with: ".")), odo >= 0 else {
            return false
        }
        return liters > 0 && odo >= 0
    }

    private var lPer100km: Double? {
        let sorted = displayedEntries.sorted { $0.odometerKm < $1.odometerKm }
        guard !sorted.isEmpty else { return nil }
        var segments: [Double] = []
        // First segment: assume starting odometer is 0
        if let first = sorted.first, first.odometerKm > 0 {
            let lPer100First = (first.liters / first.odometerKm) * 100.0
            if lPer100First.isFinite { segments.append(lPer100First) }
        }
        if sorted.count >= 2 {
            for i in 0..<(sorted.count - 1) {
                let current = sorted[i]
                let next = sorted[i + 1]
                let distance = next.odometerKm - current.odometerKm
                guard distance > 0 else { continue }
                let lPer100 = (next.liters / distance) * 100.0
                if lPer100.isFinite { segments.append(lPer100) }
            }
        }
        guard !segments.isEmpty else { return nil }
        let mean = segments.reduce(0, +) / Double(segments.count)
        return mean
    }

    private var displayValue: String {
        guard let base = lPer100km else { return "—" }
        switch unitPreference {
        case .lPer100km:
            return String(format: "%.1f", base)
        case .mpg:
            let mpg = 235.214583 / base
            return String(format: "%.1f", mpg)
        }
    }

    private var unitLabel: String {
        switch unitPreference { case .lPer100km: return "L/100km"; case .mpg: return "MPG" }
    }

    private func addEntry() {
        guard let liters = Double(litersInput.replacingOccurrences(of: ",", with: ".")), liters > 0,
              let odo = Double(odometerInput.replacingOccurrences(of: ",", with: ".")), odo >= 0 else { return }
        let entry = FuelEntry(context: context)
        entry.liters = liters
        entry.odometerKm = odo
        entry.date = date
        do {
            try context.save()
            litersInput = ""
            odometerInput = ""
            date = Date()
            inputFocus = nil
            dismissKeyboard()
        } catch {
            // In a real app, present an error. Keeping minimal per instructions.
        }
    }

    private func deleteEntries(at offsets: IndexSet) {
        offsets.map { displayedEntries[$0] }.forEach(context.delete)
        do { try context.save() } catch { }
    }

    private func beginEditing(_ entry: FuelEntry) {
        editingEntry = entry
        editLitersInput = String(format: "%g", entry.liters)
        editOdometerInput = String(format: "%g", entry.odometerKm)
        editDate = entry.date
    }

    private var canSaveEdit: Bool {
        guard let entry = editingEntry else { return false }
        let liters = Double(editLitersInput.replacingOccurrences(of: ",", with: ".")) ?? entry.liters
        let odo = Double(editOdometerInput.replacingOccurrences(of: ",", with: ".")) ?? entry.odometerKm
        return liters > 0 && odo >= 0
    }

    private func saveEditing() {
        guard let entry = editingEntry else { return }
        let liters = Double(editLitersInput.replacingOccurrences(of: ",", with: ".")) ?? entry.liters
        let odo = Double(editOdometerInput.replacingOccurrences(of: ",", with: ".")) ?? entry.odometerKm
        guard liters > 0 && odo >= 0 else { return }
        entry.liters = liters
        entry.odometerKm = odo
        entry.date = editDate
        do {
            try context.save()
            editingEntry = nil
            editFocus = nil
        } catch {
        }
    }

    private func deleteEditingEntry() {
        guard let entry = editingEntry else { return }
        context.delete(entry)
        do {
            try context.save()
            showDeleteConfirm = false
            editingEntry = nil
        } catch {
        }
    }

    private var displayedEntries: [FuelEntry] {
        let all = Array(entries)
        if !filterEnabled {
            return all.sorted { $0.odometerKm > $1.odometerKm }
        }
        let start = Calendar.current.startOfDay(for: filterStartDate)
        let end = Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: filterEndDate) ?? filterEndDate
        return all
            .filter { $0.date >= start && $0.date <= end }
            .sorted { $0.odometerKm > $1.odometerKm }
    }

    private var unitPreference: UnitPreference {
        UnitPreference(rawValue: unitPreferenceRaw) ?? .lPer100km
    }

    private func prepareExport() {
        let formatter = ISO8601DateFormatter()
        var csv = "liters,odometerKm,date\n"
        for e in entries { // preserve current fetch order (date desc) is fine for backup
            let line = String(format: "%.6f,%.6f,%@\n", e.liters, e.odometerKm, formatter.string(from: e.date))
            csv.append(line)
        }
        exportDocument = CSVDocument(data: Data(csv.utf8))
        showingExporter = true
    }

    private func importFromURL(_ url: URL) {
        var textData: String?
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        if let data = try? Data(contentsOf: url) {
            textData = String(data: data, encoding: .utf8)
        }
        guard var text = textData else { return }
        if text.hasPrefix("\u{FEFF}") { text.removeFirst() } // strip UTF-8 BOM if present
        let formatter = ISO8601DateFormatter()
        var imported: [(Double, Double, Date)] = []
        let lines = text.split(whereSeparator: { $0.isNewline })
        for (idx, rawLine) in lines.enumerated() {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            if idx == 0 && line.lowercased().hasPrefix("liters,") { continue } // skip header
            let parts = line.split(separator: ",", omittingEmptySubsequences: false).map { String($0).trimmingCharacters(in: .whitespaces) }
            guard parts.count >= 3,
                  let liters = Double(parts[0]),
                  let odo = Double(parts[1]),
                  let date = formatter.date(from: parts[2]) else { continue }
            imported.append((liters, odo, date))
        }
        guard !imported.isEmpty else { return }
        purgeAllFuelEntries()
        for (liters, odo, date) in imported {
            let e = FuelEntry(context: context)
            e.liters = liters
            e.odometerKm = odo
            e.date = date
        }
        DispatchQueue.main.async {
            do { try context.save() } catch { }
        }
    }

    private func resetApp() {
        let contextLA = LAContext()
        var error: NSError?
        let reason = "Confirm to reset all data and settings"
        let policy: LAPolicy = .deviceOwnerAuthenticationWithBiometrics
        guard contextLA.canEvaluatePolicy(policy, error: &error) else {
            // Fallback: show error
            resetErrorMessage = error?.localizedDescription ?? "Biometric authentication is unavailable."
            showingResetError = true
            return
        }
        contextLA.evaluatePolicy(policy, localizedReason: reason) { success, authError in
            DispatchQueue.main.async {
                guard success else {
                    if let authError = authError { self.resetErrorMessage = authError.localizedDescription; self.showingResetError = true }
                    return
                }
                // Wipe Core Data and merge changes so UI updates
                self.purgeAllFuelEntries()
                // Reset preferences and UI state
                self.unitPreferenceRaw = UnitPreference.lPer100km.rawValue
                self.filterEnabled = false
                self.filterStartDate = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
                self.filterEndDate = Date()
                self.litersInput = ""
                self.odometerInput = ""
                self.date = Date()
                self.showSettings = false
            }
        }
    }

    private func purgeAllFuelEntries() {
        let fetch = NSFetchRequest<NSFetchRequestResult>(entityName: "FuelEntry")
        let delete = NSBatchDeleteRequest(fetchRequest: fetch)
        delete.resultType = .resultTypeObjectIDs
        do {
            if let result = try context.execute(delete) as? NSBatchDeleteResult,
               let objectIDs = result.result as? [NSManagedObjectID] {
                let changes: [AnyHashable: Any] = [NSDeletedObjectsKey: objectIDs]
                NSManagedObjectContext.mergeChanges(fromRemoteContextSave: changes, into: [context])
            }
        } catch { }
    }
}

#Preview {
    let controller = PersistenceController(inMemory: true)
    return ContentView()
        .environment(\.managedObjectContext, controller.container.viewContext)
}

enum UnitPreference: String, CaseIterable, Identifiable {
    case lPer100km
    case mpg
    var id: String { rawValue }
}

struct SettingsView: View {
    @Binding var unitPreferenceRaw: String
    var exportAction: () -> Void
    var importAction: () -> Void
    var resetAction: () -> Void

    private var selection: Binding<UnitPreference> {
        Binding(get: { UnitPreference(rawValue: unitPreferenceRaw) ?? .lPer100km }, set: { unitPreferenceRaw = $0.rawValue })
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Units") {
                    Picker("Display Units", selection: selection) {
                        ForEach(UnitPreference.allCases) { opt in
                            Text(opt == .lPer100km ? "L/100km" : "MPG").tag(opt)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Backup") {
                    Button(role: .none) { exportAction() } label: {
                        Label("Export Backup", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) { importAction() } label: {
                        Label("Import Backup (Replace All)", systemImage: "square.and.arrow.down")
                    }
                }
                Section("Danger Zone") {
                    Button(role: .destructive) { resetAction() } label: {
                        Label("Reset App (Face ID)", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}

struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .plainText] }
    static var writableContentTypes: [UTType] { [.commaSeparatedText] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self.data = data
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

// JSON DTO removed; using CSV for backup

enum InputField: Hashable { case liters, odometer }
enum EditField: Hashable { case liters, odometer }

private func dismissKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
