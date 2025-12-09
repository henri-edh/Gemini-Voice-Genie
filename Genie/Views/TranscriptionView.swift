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
        GeometryReader { geometry in
            ScrollView {
                Text(text.isEmpty ? " " : text)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 30)
                    .frame(width: geometry.size.width)
                    .frame(minHeight: geometry.size.height)
                    .minimumScaleFactor(0.75)
                    .textSelection(.enabled)
            }
            .mask(
                LinearGradient(
                    gradient: Gradient(stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black, location: 0.15),
                        .init(color: .black, location: 0.85),
                        .init(color: .clear, location: 1)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }
}
