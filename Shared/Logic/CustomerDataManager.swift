//
//  CustomerDataManager.swift
//  Genie
//
//  Mock customer data for FlightScope BadgerAI Assistant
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
    var registeredProducts: [String]
    var orderHistory: [Order]
    
    static let empty = CustomerInfo(
        id: "",
        name: "",
        email: "",
        phone: "",
        address: "",
        membershipStatus: "",
        registeredProducts: [],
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
        // Create mock FlightScope customers for demo purposes
        let customer1 = CustomerInfo(
            id: "FS-001",
            name: "Mike Thompson",
            email: "mike.thompson@gmail.com",
            phone: "+1 (555) 123-4567",
            address: "123 Fairway Drive, Scottsdale, AZ 85255",
            membershipStatus: "FlightScope Premium",
            registeredProducts: ["Mevo+ (Serial: MV2024-78392)", "FlightScope Golf App"],
            orderHistory: [
                Order(
                    id: "FS-ORD-2024-001",
                    date: Date().addingTimeInterval(-86400 * 30),
                    product: "Mevo+ Launch Monitor",
                    status: "Delivered",
                    total: 2199.00
                ),
                Order(
                    id: "FS-ORD-2024-002",
                    date: Date().addingTimeInterval(-86400 * 15),
                    product: "Mevo+ Protective Case",
                    status: "Delivered",
                    total: 79.00
                ),
                Order(
                    id: "FS-ORD-2024-003",
                    date: Date().addingTimeInterval(-86400 * 5),
                    product: "FlightScope Alignment Stick",
                    status: "Shipped",
                    total: 49.00
                )
            ]
        )
        
        let customer2 = CustomerInfo(
            id: "FS-002",
            name: "Sarah Chen",
            email: "sarah.chen@golfpro.com",
            phone: "+1 (555) 987-6543",
            address: "456 Links Boulevard, Orlando, FL 32819",
            membershipStatus: "FlightScope Certified Fitter",
            registeredProducts: ["X3 (Serial: X3-2024-45621)", "Xi Tour (Serial: XIT-2023-89012)", "Performance Software"],
            orderHistory: [
                Order(
                    id: "FS-ORD-2024-010",
                    date: Date().addingTimeInterval(-86400 * 60),
                    product: "X3 Launch Monitor",
                    status: "Delivered",
                    total: 15999.00
                ),
                Order(
                    id: "FS-ORD-2024-011",
                    date: Date().addingTimeInterval(-86400 * 45),
                    product: "Xi Tour System",
                    status: "Delivered",
                    total: 24999.00
                ),
                Order(
                    id: "FS-ORD-2024-012",
                    date: Date().addingTimeInterval(-86400 * 2),
                    product: "Performance Software License (1 Year)",
                    status: "Processing",
                    total: 999.00
                )
            ]
        )
        
        let customer3 = CustomerInfo(
            id: "FS-003",
            name: "David Park",
            email: "d.park@email.com",
            phone: "+1 (555) 456-7890",
            address: "789 Clubhouse Lane, San Diego, CA 92128",
            membershipStatus: "Standard",
            registeredProducts: ["Mevo (Serial: MV-2023-34521)"],
            orderHistory: [
                Order(
                    id: "FS-ORD-2024-020",
                    date: Date().addingTimeInterval(-86400 * 90),
                    product: "Mevo Launch Monitor",
                    status: "Delivered",
                    total: 499.00
                ),
                Order(
                    id: "FS-ORD-2024-021",
                    date: Date().addingTimeInterval(-86400 * 10),
                    product: "Mevo+ Upgrade",
                    status: "Pending Payment",
                    total: 1799.00
                )
            ]
        )
        
        let customer4 = CustomerInfo(
            id: "FS-004",
            name: "Jennifer Williams",
            email: "jwilliams@golfacademy.edu",
            phone: "+1 (555) 321-0987",
            address: "321 Academy Way, Ponte Vedra Beach, FL 32082",
            membershipStatus: "FlightScope Education Partner",
            registeredProducts: ["Xi+ (Serial: XIP-2024-11234)", "Skills Assessment Software"],
            orderHistory: [
                Order(
                    id: "FS-ORD-2024-030",
                    date: Date().addingTimeInterval(-86400 * 120),
                    product: "Xi+ Indoor/Outdoor System",
                    status: "Delivered",
                    total: 18999.00
                ),
                Order(
                    id: "FS-ORD-2024-031",
                    date: Date().addingTimeInterval(-86400 * 7),
                    product: "Skills Assessment Software License",
                    status: "Delivered",
                    total: 599.00
                )
            ]
        )
        
        // Store by ID
        customers[customer1.id] = customer1
        customers[customer2.id] = customer2
        customers[customer3.id] = customer3
        customers[customer4.id] = customer4
        
        // Also store by email for email lookups
        customers[customer1.email.lowercased()] = customer1
        customers[customer2.email.lowercased()] = customer2
        customers[customer3.email.lowercased()] = customer3
        customers[customer4.email.lowercased()] = customer4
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
        FlightScope Customer Information:
        - Customer ID: \(customer.id)
        - Name: \(customer.name)
        - Email: \(customer.email)
        - Phone: \(customer.phone)
        - Address: \(customer.address)
        - Membership: \(customer.membershipStatus)
        
        Registered Products:
        """
        
        if customer.registeredProducts.isEmpty {
            result += "\n  No products registered."
        } else {
            for product in customer.registeredProducts {
                result += "\n  - \(product)"
            }
        }
        
        result += "\n\nOrder History:"
        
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
