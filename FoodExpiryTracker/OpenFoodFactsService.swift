import Foundation

enum OpenFoodFactsError: LocalizedError {
    case invalidBarcode
    case productNotFound
    case badServerResponse

    var errorDescription: String? {
        switch self {
        case .invalidBarcode:
            "Проверь штрихкод и попробуй еще раз."
        case .productNotFound:
            "Продукт не найден в Open Food Facts."
        case .badServerResponse:
            "Open Food Facts вернул неожиданный ответ."
        }
    }
}

struct ScannedProductInfo {
    let barcode: String
    let name: String
    let nameRu: String?
    let nameEn: String?
    let brands: String
    let quantityText: String
    let category: ProductCategory
    let imageURL: URL?

    var notesText: String {
        var parts = ["Штрихкод: \(barcode)"]

        if !brands.isEmpty {
            parts.append("Бренд: \(brands)")
        }

        return parts.joined(separator: "\n")
    }
}

struct OpenFoodFactsService {
    func product(for barcode: String, language: ResolvedLanguage) async throws -> ScannedProductInfo {
        let normalizedBarcode = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedBarcode.isEmpty,
              normalizedBarcode.allSatisfy(\.isNumber),
              let url = makeProductURL(barcode: normalizedBarcode) else {
            throw OpenFoodFactsError.invalidBarcode
        }

        var request = URLRequest(url: url)
        request.setValue(
            "FoodExpiryTracker/1.0 (personal iOS app; contact: example@example.com)",
            forHTTPHeaderField: "User-Agent"
        )

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              200..<300 ~= httpResponse.statusCode else {
            throw OpenFoodFactsError.badServerResponse
        }

        let decodedResponse = try JSONDecoder().decode(OpenFoodFactsResponse.self, from: data)
        guard decodedResponse.status == 1, let product = decodedResponse.product else {
            throw OpenFoodFactsError.productNotFound
        }

        let displayName = [
            language == .ru ? product.productNameRu : product.productNameEn,
            product.productName,
            language == .ru ? product.productNameEn : product.productNameRu,
            product.genericName
        ]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }

        guard let displayName else {
            throw OpenFoodFactsError.productNotFound
        }

        return ScannedProductInfo(
            barcode: normalizedBarcode,
            name: displayName,
            nameRu: product.productNameRu,
            nameEn: product.productNameEn,
            brands: product.brands ?? "",
            quantityText: product.quantity ?? "",
            category: ProductCategory(openFoodFactsTags: product.categoriesTags ?? []),
            imageURL: product.imageFrontURL.flatMap(URL.init(string:))
        )
    }

    private func makeProductURL(barcode: String) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "world.openfoodfacts.org"
        components.path = "/api/v2/product/\(barcode).json"
        components.queryItems = [
            URLQueryItem(
                name: "fields",
                value: "code,product_name,product_name_ru,product_name_en,generic_name,brands,quantity,categories_tags,image_front_url"
            )
        ]
        return components.url
    }
}

private struct OpenFoodFactsResponse: Decodable {
    let status: Int
    let product: OpenFoodFactsProduct?
}

private struct OpenFoodFactsProduct: Decodable {
    let productName: String?
    let productNameRu: String?
    let productNameEn: String?
    let genericName: String?
    let brands: String?
    let quantity: String?
    let categoriesTags: [String]?
    let imageFrontURL: String?

    enum CodingKeys: String, CodingKey {
        case productName = "product_name"
        case productNameRu = "product_name_ru"
        case productNameEn = "product_name_en"
        case genericName = "generic_name"
        case brands
        case quantity
        case categoriesTags = "categories_tags"
        case imageFrontURL = "image_front_url"
    }
}

extension ProductCategory {
    init(openFoodFactsTags tags: [String]) {
        let joinedTags = tags.joined(separator: " ")

        if joinedTags.contains("dair") || joinedTags.contains("cheese") || joinedTags.contains("milk") || joinedTags.contains("yogurt") {
            self = .dairy
        } else if joinedTags.contains("meat") || joinedTags.contains("poultr") || joinedTags.contains("sausage") {
            self = .meat
        } else if joinedTags.contains("fish") || joinedTags.contains("seafood") {
            self = .fish
        } else if joinedTags.contains("vegetable") || joinedTags.contains("salad") {
            self = .vegetables
        } else if joinedTags.contains("fruit") {
            self = .fruits
        } else if joinedTags.contains("cereal") || joinedTags.contains("grain") || joinedTags.contains("rice") || joinedTags.contains("pasta") {
            self = .grains
        } else if joinedTags.contains("bread") || joinedTags.contains("biscuit") || joinedTags.contains("cake") || joinedTags.contains("pastr") {
            self = .bakery
        } else if joinedTags.contains("frozen") {
            self = .frozen
        } else if joinedTags.contains("beverage") || joinedTags.contains("drink") || joinedTags.contains("juice") {
            self = .drinks
        } else if joinedTags.contains("sauce") || joinedTags.contains("condiment") {
            self = .sauces
        } else {
            self = .other
        }
    }
}
