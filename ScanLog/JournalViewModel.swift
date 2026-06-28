//
//  JournalViewModel.swift
//  ScanLog
//
//  Created by Raul Dozal on 6/27/26.
//

import Foundation
import PhotosUI
import SwiftUI
import Combine

@MainActor // bc this view model updates values that the SwiftUI screen is watching
final class JournalViewModel: ObservableObject {
    //@Published means "This specific piece of data changed"
    @Published var entries: [JournalEntry] = []
    @Published var draftText: String = ""
    @Published var isLoading: Bool = false
    @Published var isScanning: Bool = false
    @Published var errorMessage: String?
    
    @Published var editingEntryId: UUID?
    
    private let storage = JournalStorage() // save and loading from userDefaults
    private let textRecognitionService = TextRecognitionService() // handle reading text from image
    
    func loadEntries() {
        isLoading = true
        entries = storage.loadEntries()
        isLoading = false
    }
    
    func addEntry() {
        let cleanedText = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanedText.isEmpty else {
            errorMessage = "Write or scan something before saving"
            return
        }
        
        if let editingEntryId {
            guard let index = entries.firstIndex(where: {$0.id == editingEntryId}) else {
                errorMessage = "Could not find entry to update"
                return
            }
            entries[index] = JournalEntry(
                id: entries[index].id,
                text: cleanedText,
                createdAt: Date()
            )
            
        } else {
            let entry = JournalEntry(id: UUID(), text: cleanedText)
            entries.insert(entry, at: 0)
        }
        
        draftText = ""
        editingEntryId = nil
        errorMessage = nil
        storage.saveEntries(entries)
        
    }
    
    func deleteEntry(_ entry: JournalEntry) {
        entries.removeAll { $0.id == entry.id }
        storage.saveEntries(entries)
    }
    
    func editEntry(_ entry: JournalEntry) {
        editingEntryId = entry.id
        draftText = entry.text
    }
    
    func stopEditing() {
        editingEntryId = nil
        draftText = ""
    }
    
    func recognizeText(from image: UIImage) async {
        isScanning = true
        errorMessage = nil
        
        do {
            let text = try await textRecognitionService.recognizeText(from: image)
            let cleanedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if cleanedText.isEmpty {
                errorMessage = "No text found in image"
            } else {
                draftText = cleanedText
            }
        } catch {
            errorMessage = "Text scan failed: \(error.localizedDescription)"
        }
        
        isScanning = false
    }
}

