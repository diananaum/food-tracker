import Foundation

struct RecipeSuggestion: Identifiable, Decodable {
    let id: UUID
    let title: String
    let ingredients: [String]
    let steps: [String]
    let priorityProducts: [String]
    let estimatedMinutes: Int

    init(
        id: UUID = UUID(),
        title: String,
        ingredients: [String],
        steps: [String],
        priorityProducts: [String],
        estimatedMinutes: Int
    ) {
        self.id = id
        self.title = title
        self.ingredients = ingredients
        self.steps = steps
        self.priorityProducts = priorityProducts
        self.estimatedMinutes = estimatedMinutes
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case ingredients
        case steps
        case priorityProducts
        case estimatedMinutes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decode(String.self, forKey: .title)
        ingredients = try container.decode([String].self, forKey: .ingredients)
        steps = try container.decode([String].self, forKey: .steps)
        priorityProducts = try container.decodeIfPresent([String].self, forKey: .priorityProducts) ?? []
        estimatedMinutes = try container.decodeIfPresent(Int.self, forKey: .estimatedMinutes) ?? 20
    }
}

struct RecipeRequest: Encodable {
    let products: [RecipeProduct]
    let preferences: String
}

struct RecipeProduct: Encodable {
    let name: String
    let category: String
    let quantity: String
    let daysUntilExpiry: Int
}

struct RecipeResponse: Decodable {
    let recipes: [RecipeSuggestion]
}
