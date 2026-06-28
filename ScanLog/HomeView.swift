//
//  HomeView.swift
//  ScanLog
//
//  Created by Raul Dozal on 6/27/26.
//

import SwiftUI
import PhotosUI

struct HomeView: View {
    // @StateObject means "This view owns this observable object"
    @StateObject private var viewModel = JournalViewModel()
    // @State "This view owns this simple value"
    @State private var selectedPhotoItem: PhotosPickerItem? // optional
    @State private var searchText: String = ""
    
    var body: some View {
        NavigationStack {
            Group { // Group bc two main states
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 10) {
                            headerSection
                            editorSection
                            actionSection
                            entriesSection
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("ScanLog")
            .task {
                // screen will automatically update bc entries inside viewModel is @Published
                viewModel.loadEntries()
            }
            .alert(
                "ScanLog",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil},
                    set: { if !$0 {viewModel.errorMessage = nil} }
                )
            ) {
                Button("OK", role: .cancel) { // allows user to clear alert
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                    guard let newItem else { return }
                Task {
                    await loadImageFromPhotoItem(newItem)
                    selectedPhotoItem = nil
                }
            }
            .searchable(text: $searchText, prompt: "Search Entries")
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Write or scan your thoughts.")
                .font(.title)
                .fontWeight(.bold)
            
            Text("Scan notes, edit the extracted text, and save it as a journal entry!")
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
    
    private var editorSection: some View {
        TextEditor(text: $viewModel.draftText) // binding the text to $viewModel.draftText
            .frame(minHeight: 170)
            .padding(8)
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(Color(.separator), lineWidth: 1)
            )
            .overlay(alignment: .topLeading) {
                if viewModel.draftText.isEmpty {
                    Text("Type here, or select a note image...")
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
    }
    
    private var actionSection: some View {
        VStack(spacing: 12) {
            if viewModel.isScanning {
                ProgressView()
                    .frame(maxWidth: .infinity)
            }
            
            PhotosPicker(
                selection: $selectedPhotoItem,
                matching: .images,
                photoLibrary: .shared()
            ) {
                Label("Gallery", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.isScanning)
            
            Button {
                viewModel.addEntry()
            } label: {
                Label(
                    viewModel.editingEntryId == nil ? "Save Entry" : "Update Entry", systemImage: "square.and.arrow.down")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isScanning || viewModel.draftText.isEmpty)
            
            if viewModel.editingEntryId != nil {
                Button {
                    viewModel.stopEditing()
                } label: {
                    Label("Stop Editing", systemImage: "xmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
    
    private var entriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Journal Entries")
                    .font(.headline)
                
                Spacer()
                
                Text("\(filteredEntries.count) of \(viewModel.entries.count)")
            }
            if viewModel.entries.isEmpty {
                Text("No entries yet!")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(.secondarySystemBackground))
                    )
            } else if filteredEntries.isEmpty {
                Text("No entries matching your search!")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(.secondarySystemBackground))
                    )
            } else {
                ForEach(filteredEntries) { entry in
                    EntryCardView(
                        entry: entry,
                        onEdit: {viewModel.editEntry(entry)},
                        onDelete: {viewModel.deleteEntry(entry)}
                    )
                }
            }
        }
    }
    
    private var filteredEntries: [JournalEntry] {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return viewModel.entries
        } else {
            return viewModel.entries.filter {
                $0.text.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    private func loadImageFromPhotoItem(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                // if either step fails we show the errorMessage
                viewModel.errorMessage = "Could not load the selected image!"
                return
            }
            
            await viewModel.recognizeText(from: image)
        } catch {
            viewModel.errorMessage = "Could not read the selected image!"
        }
    }
}

#Preview {
    HomeView()
}
