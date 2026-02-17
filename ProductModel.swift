import Foundation

// MARK: - Product Model
struct Product: Codable, Identifiable {
    let id: String
    let productCategory: String
    let productName: String
    let price: String
    let shortDescription: String
    let specification: String
    let photoLink: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case productCategory = "product category"
        case productName = "product name"
        case price
        case shortDescription = "short description"
        case specification
        case photoLink = "photo link"
    }
}
