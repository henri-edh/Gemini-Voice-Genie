//
//  CustomerInfoPanelView.swift
//  Genie
//
//  Created by John Bean on 12/13/25.
//

import SwiftUI
import Combine

struct CustomerInfoPanelView: View {
    
    @ObservedObject var customerDataManager: CustomerDataManager
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "person.crop.circle.badge.questionmark")
                    .font(.title2)
                Text("Customer Service")
                    .font(.headline)
                Spacer()
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Customer Info Section
                    if let customer = customerDataManager.currentCustomer {
                        customerInfoSection(customer: customer)
                    } else {
                        emptyCustomerState
                    }
                    
                    // Images Section
                    if !customerDataManager.displayedImages.isEmpty {
                        imagesSection
                    }
                }
                .padding()
            }
        }
        .frame(width: 300)
        .background(Color(NSColor.windowBackgroundColor))
    }
    
    // MARK: - Customer Info Section
    
    private func customerInfoSection(customer: CustomerInfo) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Customer Header
            HStack {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.accentColor)
                
                VStack(alignment: .leading) {
                    Text(customer.name)
                        .font(.headline)
                    Text(customer.id)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                membershipBadge(status: customer.membershipStatus)
            }
            
            Divider()
            
            // Contact Info
            Group {
                infoRow(icon: "envelope.fill", label: "Email", value: customer.email)
                infoRow(icon: "phone.fill", label: "Phone", value: customer.phone)
                infoRow(icon: "location.fill", label: "Address", value: customer.address)
            }
            
            Divider()
            
            // Order History
            VStack(alignment: .leading, spacing: 8) {
                Text("Order History")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                if customer.orderHistory.isEmpty {
                    Text("No orders on file")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    ForEach(customer.orderHistory) { order in
                        orderRow(order: order)
                    }
                }
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
    
    private func infoRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.callout)
            }
        }
    }
    
    private func membershipBadge(status: String) -> some View {
        Group {
            if status.isEmpty || status == "None" {
                EmptyView()
            } else {
                Text(status)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.accentColor.opacity(0.2))
                    .foregroundColor(.accentColor)
                    .cornerRadius(4)
            }
        }
    }
    
    private func orderRow(order: Order) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(order.product)
                    .font(.callout)
                    .lineLimit(1)
                Spacer()
                Text(order.formattedTotal)
                    .font(.callout)
                    .fontWeight(.medium)
            }
            
            HStack {
                Text(order.formattedDate)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                statusBadge(status: order.status)
            }
        }
        .padding(8)
        .background(Color(NSColor.textBackgroundColor))
        .cornerRadius(4)
    }
    
    private func statusBadge(status: String) -> some View {
        Text(status)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(statusColor(for: status).opacity(0.2))
            .foregroundColor(statusColor(for: status))
            .cornerRadius(4)
    }
    
    private func statusColor(for status: String) -> Color {
        switch status.lowercased() {
            case "delivered":
                return .green
            case "shipped":
                return .blue
            case "processing":
                return .orange
            case "cancelled":
                return .red
            default:
                return .secondary
        }
    }
    
    // MARK: - Empty State
    
    private var emptyCustomerState: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            
            Text("No Customer Selected")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Ask the agent to look up a customer by name, email, or ID.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            // Show hint for demo
            VStack(alignment: .leading, spacing: 4) {
                Text("Try:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("\"Look up John Appleseed\"")
                    .font(.caption)
                    .italic()
                Text("\"Find customer CUST-002\"")
                    .font(.caption)
                    .italic()
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
    
    // MARK: - Images Section
    
    private var imagesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Images")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button(action: {
                    customerDataManager.clearImages()
                }) {
                    Text("Clear")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundColor(.accentColor)
            }
            
            ForEach(customerDataManager.displayedImages) { image in
                imageCard(image: image)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
    
    private func imageCard(image: DisplayedImage) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: URL(string: image.url)) { phase in
                switch phase {
                    case .empty:
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .frame(height: 150)
                    case .success(let loadedImage):
                        loadedImage
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: .infinity)
                            .cornerRadius(4)
                    case .failure:
                        VStack {
                            Image(systemName: "photo")
                                .font(.largeTitle)
                                .foregroundColor(.secondary)
                            Text("Failed to load image")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 100)
                        .background(Color(NSColor.controlBackgroundColor))
                        .cornerRadius(4)
                    @unknown default:
                        EmptyView()
                }
            }
            
            if let title = image.title, !title.isEmpty {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(8)
        .background(Color(NSColor.textBackgroundColor))
        .cornerRadius(4)
    }
}
