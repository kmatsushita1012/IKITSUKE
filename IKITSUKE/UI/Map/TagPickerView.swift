//
//  TagPickerView.swift
//  IKITSUKE
//
//  Created by 松下和也 on 2026/02/20.
//

import SwiftUI

struct TagPickerView: View {
    let allTags: [Tag]
    @Binding var selectedTagIds: Set<UUID>

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if selectedTagIds.isEmpty {
                Text("未選択")
                    .foregroundStyle(.secondary)
            } else {
                let selectedTags = allTags.filter { selectedTagIds.contains($0.id) }
                FlowLayout(alignment: .leading, spacing: 8) {
                    ForEach(selectedTags) { tag in
                        let bg = Color(hex: tag.colorHex) ?? Color.gray.opacity(0.2)
                        let fg: Color = (Color.isLightHex(tag.colorHex) ?? true) ? .black : .white
                        Menu {
                            Button("削除", role: .destructive) {
                                selectedTagIds.remove(tag.id)
                            }
                        } label: {
                            Text(tag.name)
                                .font(.footnote)
                                .foregroundStyle(fg)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(bg)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(.quaternary, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            }
            Menu {
                let candidates = allTags.filter { !selectedTagIds.contains($0.id) }
                if candidates.isEmpty {
                    Text("追加できるタグがありません")
                } else {
                    ForEach(candidates) { tag in
                        Button(tag.name) {
                            selectedTagIds.insert(tag.id)
                        }
                    }
                }
            } label: {
                Label("追加", systemImage: "plus")
                    .labelStyle(.titleOnly)
            }
            .buttonStyle(.bordered)
        }
    }
}

