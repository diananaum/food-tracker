import Foundation
import SwiftData

@Model
final class ProductItem {
    var id: UUID
    var name: String
    var localizedNameRu: String?
    var localizedNameEn: String?
    var categoryRawValue: String
    var quantity: Double
    var unit: String
    var purchaseDate: Date
    var expiryDate: Date
    var storageLocation: String
    var notes: String
    var isOpened: Bool
    var reminderDaysBefore: Int
    var imageURLString: String?
    @Attribute(.externalStorage) var photoData: Data?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        localizedNameRu: String? = nil,
        localizedNameEn: String? = nil,
        category: ProductCategory,
        quantity: Double = 1,
        unit: String = "шт",
        purchaseDate: Date = .now,
        expiryDate: Date,
        storageLocation: String = "Холодильник",
        notes: String = "",
        isOpened: Bool = false,
        reminderDaysBefore: Int = 2,
        imageURLString: String? = nil,
        photoData: Data? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.localizedNameRu = localizedNameRu
        self.localizedNameEn = localizedNameEn
        self.categoryRawValue = category.rawValue
        self.quantity = quantity
        self.unit = unit
        self.purchaseDate = purchaseDate
        self.expiryDate = expiryDate
        self.storageLocation = storageLocation
        self.notes = notes
        self.isOpened = isOpened
        self.reminderDaysBefore = reminderDaysBefore
        self.imageURLString = imageURLString
        self.photoData = photoData
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

extension ProductItem {
    var category: ProductCategory {
        get { ProductCategory(rawValue: categoryRawValue) ?? .other }
        set { categoryRawValue = newValue.rawValue }
    }

    func displayName(language: ResolvedLanguage) -> String {
        switch language {
        case .ru:
            localizedNameRu?.nilIfBlank ?? name
        case .en:
            localizedNameEn?.nilIfBlank ?? name
        }
    }

    var daysUntilExpiry: Int {
        Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: .now),
            to: Calendar.current.startOfDay(for: expiryDate)
        ).day ?? 0
    }

    var expiryStatus: ExpiryStatus {
        if daysUntilExpiry < 0 {
            return .expired
        }

        if daysUntilExpiry <= 1 {
            return .urgent
        }

        if daysUntilExpiry <= 3 {
            return .soon
        }

        return .fresh
    }

    var notificationIdentifier: String {
        "product-expiry-\(id.uuidString)"
    }

    var displayQuantity: String {
        let formattedQuantity = quantity.formatted(
            .number
                .precision(.fractionLength(0...2))
        )
        return "\(formattedQuantity) \(unit)"
    }
}

private extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

enum ProductCategory: String, CaseIterable, Identifiable, Codable {
    case dairy = "Молочные"
    case meat = "Мясо"
    case fish = "Рыба"
    case vegetables = "Овощи"
    case fruits = "Фрукты"
    case grains = "Крупы"
    case bakery = "Выпечка"
    case frozen = "Заморозка"
    case drinks = "Напитки"
    case sauces = "Соусы"
    case other = "Другое"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .dairy:
            "waterbottle"
        case .meat:
            "fork.knife"
        case .fish:
            "fish"
        case .vegetables:
            "carrot"
        case .fruits:
            "apple.logo"
        case .grains:
            "takeoutbag.and.cup.and.straw"
        case .bakery:
            "birthday.cake"
        case .frozen:
            "snowflake"
        case .drinks:
            "cup.and.saucer"
        case .sauces:
            "drop"
        case .other:
            "shippingbox"
        }
    }
}

enum ExpiryStatus {
    case expired
    case urgent
    case soon
    case fresh

    var title: String {
        switch self {
        case .expired:
            "Просрочено"
        case .urgent:
            "Срочно"
        case .soon:
            "Скоро"
        case .fresh:
            "Свежий"
        }
    }
}
