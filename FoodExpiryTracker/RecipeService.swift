import Foundation

enum RecipeServiceError: LocalizedError {
    case invalidURL
    case badServerResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "Неверный URL backend."
        case .badServerResponse:
            "Backend вернул неожиданный ответ."
        }
    }
}

struct RecipeService {
    func generateRecipes(
        from products: [ProductItem],
        preferences: String,
        backendURLString: String,
        language: ResolvedLanguage
    ) async throws -> [RecipeSuggestion] {
        let urgentProducts = products
            .sorted { $0.expiryDate < $1.expiryDate }
            .prefix(8)

        guard !backendURLString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return Self.localSuggestions(
                from: Array(urgentProducts),
                preferences: preferences,
                language: language
            )
        }

        guard let url = URL(string: backendURLString) else {
            throw RecipeServiceError.invalidURL
        }

        let recipeProducts = urgentProducts.map {
            RecipeProduct(
                name: $0.displayName(language: language),
                category: $0.category.displayName(language: language),
                quantity: $0.displayQuantity,
                daysUntilExpiry: $0.daysUntilExpiry
            )
        }
        let requestBody = RecipeRequest(products: recipeProducts, preferences: preferences)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              200..<300 ~= httpResponse.statusCode else {
            throw RecipeServiceError.badServerResponse
        }

        return try JSONDecoder().decode(RecipeResponse.self, from: data).recipes
    }

    static func localSuggestions(
        from products: [ProductItem],
        preferences: String,
        language: ResolvedLanguage
    ) -> [RecipeSuggestion] {
        let names = products.map { $0.displayName(language: language) }
        let priorityNames = Array(names.prefix(4))

        guard !priorityNames.isEmpty else {
            return []
        }

        return [
            RecipeSuggestion(
                title: language == .ru ? "Быстрая сковорода из продуктов с ближайшим сроком" : "Quick skillet with soon-expiring products",
                ingredients: priorityNames + (language == .ru ? ["оливковое масло", "соль", "перец"] : ["olive oil", "salt", "pepper"]),
                steps: language == .ru ? [
                    "Нарежь продукты небольшими кусочками.",
                    "Обжарь плотные ингредиенты первыми, затем добавь более мягкие.",
                    "Доведи до вкуса солью, перцем и любимыми специями."
                ] : [
                    "Cut the products into small pieces.",
                    "Cook firm ingredients first, then add softer ones.",
                    "Season with salt, pepper, and your favorite spices."
                ],
                priorityProducts: priorityNames,
                estimatedMinutes: 20
            ),
            RecipeSuggestion(
                title: language == .ru ? "Теплый салат без лишней подготовки" : "Warm salad with minimal prep",
                ingredients: priorityNames + (language == .ru ? ["зелень или крупа по желанию", "заправка"] : ["greens or grains", "dressing"]),
                steps: language == .ru ? [
                    "Подготовь основу: зелень, рис, пасту или хлеб.",
                    "Добавь продукты, которые нужно использовать первыми.",
                    "Смешай с простой заправкой и подавай теплым или холодным."
                ] : [
                    "Prepare a base: greens, rice, pasta, or bread.",
                    "Add the products that should be used first.",
                    "Mix with a simple dressing and serve warm or cold."
                ],
                priorityProducts: priorityNames,
                estimatedMinutes: 15
            )
        ]
    }
}
