//
//  DisplayPickerView.swift
//  Genie
//
//  Created by John Bean on 12/7/25.
//

import SwiftUI
import ScreenCaptureKit

struct DisplayPickerView: View {
    @ObservedObject var viewModel: VoiceChatViewModel
    @Binding var isPresented: Bool
    
    let columns = [GridItem(.adaptive(minimum: 150))]
    
    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(viewModel.availableDisplays, id: \.displayID) { displayObj in
                    let display = displayObj as! SCDisplay
                    Button {
                        Task {
                            if viewModel.isConnected {
                                await viewModel.startScreenSharing(with: display)
                            } else {
                                await viewModel.connect(withScreenSharing: true, display: display)
                            }
                            isPresented = false
                        }
                    } label: {
                        VStack {
                            if let image = viewModel.getDisplayPreview(for: display) {
                                Image(nsImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(height: 100)
                                    .cornerRadius(8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.blue.opacity(0.5), lineWidth: 1)
                                    )
                            } else {
                                Rectangle()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(height: 100)
                                    .aspectRatio(1.6, contentMode: .fit)
                                    .cornerRadius(8)
                            }
                            
                            Text("Display \(display.displayID)")
                                .font(.caption)
                                .foregroundColor(.primary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
        .frame(width: 400, height: 300)
    }
    
}
