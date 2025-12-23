//
//  CustomerDataManager.swift
//  Genie
//
//  Created by John Bean on 12/13/25.
//

import Foundation
import SwiftUI
import Combine

// MARK: - Customer Models

struct Order: Identifiable, Codable {
    let id: String
    let date: Date
    let product: String
    let status: String
    let total: Double
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
    
    var formattedTotal: String {
        String(format: "$%.2f", total)
    }
}

struct CustomerInfo: Identifiable, Codable {
    var id: String
    var name: String
    var email: String
    var phone: String
    var address: String
    var membershipStatus: String
    var orderHistory: [Order]
    
    static let empty = CustomerInfo(
        id: "",
        name: "",
        email: "",
        phone: "",
        address: "",
        membershipStatus: "",
        orderHistory: []
    )
}

// MARK: - Displayed Image

struct DisplayedImage: Identifiable {
    let id = UUID()
    let url: String
    let title: String?
}

// MARK: - Customer Data Manager

@MainActor
final class CustomerDataManager: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var currentCustomer: CustomerInfo?
    @Published var displayedImages: [DisplayedImage] = []
    @Published var lastLookupResult: String = ""
    
    // MARK: - Mock Database
    
    private var customers: [String: CustomerInfo] = [:]
    
    // MARK: - Initialization
    
    init() {
        setupMockData()
    }
    
    private func setupMockData() {
        // Create some mock customers for demo purposes
        let customer1 = CustomerInfo(
            id: "CUST-001",
            name: "John Appleseed",
            email: "john.appleseed@icloud.com",
            phone: "+1 (555) 123-4567",
            address: "1 Infinite Loop, Cupertino, CA 95014",
            membershipStatus: "Apple One Premier",
            orderHistory: [
                Order(
                    id: "ORD-2024-001",
                    date: Date().addingTimeInterval(-86400 * 30),
                    product: "iPhone 15 Pro Max 256GB",
                    status: "Delivered",
                    total: 1199.00
                ),
                Order(
                    id: "ORD-2024-002",
                    date: Date().addingTimeInterval(-86400 * 15),
                    product: "AirPods Pro (2nd Gen)",
                    status: "Delivered",
                    total: 249.00
                ),
                Order(
                    id: "ORD-2024-003",
                    date: Date().addingTimeInterval(-86400 * 5),
                    product: "MacBook Pro 14\" M3 Pro",
                    status: "Shipped",
                    total: 1999.00
                )
            ]
        )
        
        let customer2 = CustomerInfo(
            id: "CUST-002",
            name: "Sarah Chen",
            email: "sarah.chen@gmail.com",
            phone: "+1 (555) 987-6543",
            address: "456 Market Street, San Francisco, CA 94102",
            membershipStatus: "Apple One Individual",
            orderHistory: [
                Order(
                    id: "ORD-2024-010",
                    date: Date().addingTimeInterval(-86400 * 60),
                    product: "iPad Pro 12.9\" M2",
                    status: "Delivered",
                    total: 1099.00
                ),
                Order(
                    id: "ORD-2024-011",
                    date: Date().addingTimeInterval(-86400 * 2),
                    product: "Apple Pencil (2nd Gen)",
                    status: "Processing",
                    total: 129.00
                )
            ]
        )
        
        let customer3 = CustomerInfo(
            id: "CUST-003",
            name: "Michael Johnson",
            email: "m.johnson@outlook.com",
            phone: "+1 (555) 456-7890",
            address: "789 Broadway, New York, NY 10003",
            membershipStatus: "None",
            orderHistory: [
                Order(
                    id: "ORD-2024-020",
                    date: Date().addingTimeInterval(-86400 * 90),
                    product: "Apple Watch Ultra 2",
                    status: "Delivered",
                    total: 799.00
                )
            ]
        )
        
        // Store by ID
        customers[customer1.id] = customer1
        customers[customer2.id] = customer2
        customers[customer3.id] = customer3
        
        // Also store by email for email lookups
        customers[customer1.email.lowercased()] = customer1
        customers[customer2.email.lowercased()] = customer2
        customers[customer3.email.lowercased()] = customer3
    }
    
    // MARK: - CRUD Operations
    
    /// Look up a customer by ID or email
    func lookupCustomer(query: String) -> CustomerInfo? {
        // Try exact ID match first
        if let customer = customers[query] {
            currentCustomer = customer
            lastLookupResult = "Found customer: \(customer.name)"
            return customer
        }
        
        // Try email match (case-insensitive)
        if let customer = customers[query.lowercased()] {
            currentCustomer = customer
            lastLookupResult = "Found customer: \(customer.name)"
            return customer
        }
        
        // Try partial match on name or email
        for customer in customers.values {
            if customer.name.lowercased().contains(query.lowercased()) ||
                customer.email.lowercased().contains(query.lowercased()) {
                currentCustomer = customer
                lastLookupResult = "Found customer: \(customer.name)"
                return customer
            }
        }
        
        lastLookupResult = "No customer found for: \(query)"
        return nil
    }
    
    /// Update a specific field for a customer
    func updateCustomer(customerId: String, field: String, value: String) -> Bool {
        guard var customer = customers[customerId] else {
            return false
        }
        
        switch field.lowercased() {
            case "name":
                customer.name = value
            case "email":
                // Remove old email mapping
                customers.removeValue(forKey: customer.email.lowercased())
                customer.email = value
                // Add new email mapping
                customers[value.lowercased()] = customer
            case "phone":
                customer.phone = value
            case "address":
                customer.address = value
            case "membership_status", "membershipstatus", "membership":
                customer.membershipStatus = value
            default:
                return false
        }
        
        // Update the customer in our mock database
        customers[customerId] = customer
        
        // Update current customer if it's the same one
        if currentCustomer?.id == customerId {
            currentCustomer = customer
        }
        
        return true
    }
    
    /// Format customer info as a string for the AI response
    func formatCustomerInfo(_ customer: CustomerInfo) -> String {
        var result = """
        Customer Information:
        - ID: \(customer.id)
        - Name: \(customer.name)
        - Email: \(customer.email)
        - Phone: \(customer.phone)
        - Address: \(customer.address)
        - Membership: \(customer.membershipStatus)
        
        Order History:
        """
        
        if customer.orderHistory.isEmpty {
            result += "\n  No orders on file."
        } else {
            for order in customer.orderHistory {
                result += "\n  - \(order.formattedDate): \(order.product) (\(order.status)) - \(order.formattedTotal)"
            }
        }
        
        return result
    }
    
    // MARK: - Image Display
    
    /// Add an image to the display panel
    func displayImage(url: String, title: String?) {
        let image = DisplayedImage(url: url, title: title)
        displayedImages.append(image)
    }
    
    /// Clear all displayed images
    func clearImages() {
        displayedImages.removeAll()
    }
    
    /// Clear current customer
    func clearCustomer() {
        currentCustomer = nil
        lastLookupResult = ""
    }
    
    /// Reset all state
    func reset() {
        clearCustomer()
        clearImages()
    }
}
