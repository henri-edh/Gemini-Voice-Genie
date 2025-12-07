//
//  TranscriptionView.swift
//  Genie
//
//  Created by John Bean on 12/7/25.
//

import SwiftUI

struct TranscriptionView: View {
    let text: String
    
    var body: some View {
        ScrollView {
            Text(text.isEmpty ? " " : text)
                .font(.system(size: 15, weight: .regular))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 30)
                .frame(maxWidth: .infinity)
        }
        .frame(maxHeight: .infinity)
    }
}
