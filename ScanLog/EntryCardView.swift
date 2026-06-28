//
//  EntryCardView.swift
//  ScanLog
//
//  Created by Raul Dozal on 6/27/26.
//

import SwiftUI

struct EntryCardView: View {
    let entry: JournalEntry
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    private var formattedDate: String {
        entry.createdAt.formatted(date: .abbreviated, time: .shortened)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(formattedDate)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            Text(entry.text)
                .font(.body)
                
            HStack {
                Spacer()
                
                Button(action: onEdit) {
                    Label("Edit", systemImage: "pencil")
                }
                .font(.subheadline)
                
                Button(role: .destructive, action: onDelete) {
                    Label("Delete", systemImage: "trash")
                }
                .font(.subheadline)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemBackground))
        )
    }
}

//#Preview {
//    EntryCardView()
//}
