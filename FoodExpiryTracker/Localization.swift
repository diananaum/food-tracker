import Foundation

enum ResolvedLanguage: String {
    case ru
    case en
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case ru
    case en

    var id: String { rawValue }

    var resolvedLanguage: ResolvedLanguage {
        switch self {
        case .ru:
            .ru
        case .en:
            .en
        case .system:
            Locale.preferredLanguages.first?.lowercased().hasPrefix("ru") == true ? .ru : .en
        }
    }

    func displayName(in language: ResolvedLanguage) -> String {
        switch self {
        case .system:
            language == .ru ? "Как в системе" : "System"
        case .ru:
            language == .ru ? "Русский" : "Russian"
        case .en:
            language == .ru ? "Английский" : "English"
        }
    }
}

struct L10n {
    let appLanguage: AppLanguage

    init(appLanguage: AppLanguage) {
        self.appLanguage = appLanguage
    }

    var resolvedLanguage: ResolvedLanguage {
        appLanguage.resolvedLanguage
    }

    func t(_ key: String) -> String {
        let dictionary = resolvedLanguage == .ru ? Self.ru : Self.en
        return dictionary[key] ?? Self.en[key] ?? key
    }

    static let defaultLanguageKey = "appLanguage"

    static func appLanguage(from rawValue: String) -> AppLanguage {
        AppLanguage(rawValue: rawValue) ?? .system
    }

    private static let ru: [String: String] = [
        "tab.today": "Сегодня",
        "tab.products": "Продукты",
        "tab.recipes": "Рецепты",
        "tab.settings": "Настройки",
        "app.title": "Food Tracker",
        "add": "Добавить",
        "add.product": "Добавить продукт",
        "edit": "Изменить",
        "used": "Использовано",
        "save": "Сохранить",
        "cancel": "Отмена",
        "ok": "ОК",
        "delete.product": "Удалить продукт",
        "expired": "Просрочено",
        "urgent": "Срочно",
        "soon": "Скоро",
        "fresh": "Свежий",
        "selected": "Выбрано",
        "not.selected": "Не выбрано",
        "today.tomorrow": "Сегодня и завтра",
        "next.3.days": "Ближайшие 3 дня",
        "empty.add.product": "Добавь первый продукт",
        "empty.add.product.description": "Приложение начнет показывать сроки годности и напоминать заранее.",
        "products.title": "Продукты",
        "category": "Категория",
        "all": "Все",
        "no.products": "Нет продуктов",
        "nothing.found": "Ничего не найдено",
        "search.product": "Название продукта",
        "search.change": "Попробуй изменить поиск или фильтр категории.",
        "quantity": "Количество",
        "expires.on": "Годно до",
        "status": "Статус",
        "notes": "Заметки",
        "new.product": "Новый продукт",
        "scan": "Сканирование",
        "scan.camera": "Сканировать камерой",
        "scan.iphone.only": "Сканирование доступно на iPhone",
        "barcode.manual": "Штрихкод вручную",
        "barcode": "Штрихкод",
        "brand": "Бренд",
        "scanner.unavailable": "Сканер недоступен",
        "scanner.unavailable.description": "Попробуй запустить на реальном iPhone или введи штрихкод вручную.",
        "done": "Готово",
        "barcode.invalid": "Проверь штрихкод и попробуй еще раз.",
        "product.not.found": "Продукт не найден в Open Food Facts.",
        "server.error": "Open Food Facts вернул неожиданный ответ.",
        "invalid.backend.url": "Неверный URL backend.",
        "bad.backend.response": "Backend вернул неожиданный ответ.",
        "photo": "Фото",
        "take.photo": "Сделать фото",
        "photo.iphone.only": "Фото с камеры доступно на iPhone",
        "delete.photo": "Удалить фото",
        "photo.footer": "Если Open Food Facts найдет фото по штрихкоду, оно подставится автоматически. Если фото нет, можно сделать свое.",
        "product": "Продукт",
        "name": "Название",
        "unit": "Ед.",
        "expiry": "Срок годности",
        "remind.before": "Напомнить за %@ дн.",
        "additional": "Дополнительно",
        "opened": "Упаковка открыта",
        "lookup.done": "Готово: данные продукта найдены.",
        "recipes.preferences": "Предпочтения: без мяса, быстро, без лактозы...",
        "suggest.recipes": "Предложить рецепты",
        "making.ideas": "Готовлю идеи...",
        "recipe.footer.local": "Пока backend не указан, приложение покажет простые локальные идеи. Для настоящего ИИ добавь URL backend в настройках.",
        "recipe.footer.backend": "Рецепты будут запрошены через backend.",
        "use.first": "Выбери продукты для рецепта",
        "no.urgent.products": "Нет срочных продуктов",
        "no.urgent.description": "Когда продукты будут близко к сроку годности, рецепты появятся здесь.",
        "ingredients": "Ингредиенты",
        "steps": "Шаги",
        "minutes": "%@ мин",
        "notifications": "Уведомления",
        "reminder.time": "Время: %@:00",
        "allow.notifications": "Разрешить уведомления",
        "ai.recipes": "AI-рецепты",
        "backend.url": "Backend URL",
        "food.preferences": "Пищевые предпочтения",
        "ai.footer": "Не вставляй OpenAI API ключ в iPhone-приложение. Лучше сделай маленький backend, который хранит ключ у себя и возвращает JSON с рецептами.",
        "language": "Язык",
        "language.app": "Язык приложения",
        "date.title": "Срок годности",
        "days.ago": "%@ дн. назад",
        "today": "сегодня",
        "tomorrow": "завтра",
        "in.days": "через %@ дн."
    ]

    private static let en: [String: String] = [
        "tab.today": "Today",
        "tab.products": "Products",
        "tab.recipes": "Recipes",
        "tab.settings": "Settings",
        "app.title": "Food Tracker",
        "add": "Add",
        "add.product": "Add product",
        "edit": "Edit",
        "used": "Used",
        "save": "Save",
        "cancel": "Cancel",
        "ok": "OK",
        "delete.product": "Delete product",
        "expired": "Expired",
        "urgent": "Urgent",
        "soon": "Soon",
        "fresh": "Fresh",
        "selected": "Selected",
        "not.selected": "Not selected",
        "today.tomorrow": "Today and tomorrow",
        "next.3.days": "Next 3 days",
        "empty.add.product": "Add your first product",
        "empty.add.product.description": "The app will start showing expiry dates and reminders.",
        "products.title": "Products",
        "category": "Category",
        "all": "All",
        "no.products": "No products",
        "nothing.found": "Nothing found",
        "search.product": "Product name",
        "search.change": "Try changing search or category filter.",
        "quantity": "Quantity",
        "expires.on": "Expires on",
        "status": "Status",
        "notes": "Notes",
        "new.product": "New product",
        "scan": "Scanning",
        "scan.camera": "Scan with camera",
        "scan.iphone.only": "Scanning is available on iPhone",
        "barcode.manual": "Enter barcode manually",
        "barcode": "Barcode",
        "brand": "Brand",
        "scanner.unavailable": "Scanner unavailable",
        "scanner.unavailable.description": "Try running on a real iPhone or enter the barcode manually.",
        "done": "Done",
        "barcode.invalid": "Check the barcode and try again.",
        "product.not.found": "Product was not found in Open Food Facts.",
        "server.error": "Open Food Facts returned an unexpected response.",
        "invalid.backend.url": "Invalid backend URL.",
        "bad.backend.response": "Backend returned an unexpected response.",
        "photo": "Photo",
        "take.photo": "Take photo",
        "photo.iphone.only": "Camera photo is available on iPhone",
        "delete.photo": "Delete photo",
        "photo.footer": "If Open Food Facts finds a product photo, it will be added automatically. If there is no photo, you can take your own.",
        "product": "Product",
        "name": "Name",
        "unit": "Unit",
        "expiry": "Expiry date",
        "remind.before": "Remind %@ days before",
        "additional": "Additional",
        "opened": "Package opened",
        "lookup.done": "Done: product data found.",
        "recipes.preferences": "Preferences: meat-free, quick, lactose-free...",
        "suggest.recipes": "Suggest recipes",
        "making.ideas": "Preparing ideas...",
        "recipe.footer.local": "No backend is set yet, so the app will show simple local ideas. Add a backend URL in settings for real AI recipes.",
        "recipe.footer.backend": "Recipes will be requested through the backend.",
        "use.first": "Choose products for a recipe",
        "no.urgent.products": "No urgent products",
        "no.urgent.description": "Products close to their expiry date will appear here.",
        "ingredients": "Ingredients",
        "steps": "Steps",
        "minutes": "%@ min",
        "notifications": "Notifications",
        "reminder.time": "Time: %@:00",
        "allow.notifications": "Allow notifications",
        "ai.recipes": "AI recipes",
        "backend.url": "Backend URL",
        "food.preferences": "Food preferences",
        "ai.footer": "Do not put an OpenAI API key into the iPhone app. Use a small backend that keeps the key server-side and returns recipe JSON.",
        "language": "Language",
        "language.app": "App language",
        "date.title": "Expiry date",
        "days.ago": "%@ days ago",
        "today": "today",
        "tomorrow": "tomorrow",
        "in.days": "in %@ days"
    ]
}

extension ProductCategory {
    func displayName(language: ResolvedLanguage) -> String {
        switch (self, language) {
        case (.dairy, .ru): "Молочные"
        case (.dairy, .en): "Dairy"
        case (.meat, .ru): "Мясо"
        case (.meat, .en): "Meat"
        case (.fish, .ru): "Рыба"
        case (.fish, .en): "Fish"
        case (.vegetables, .ru): "Овощи"
        case (.vegetables, .en): "Vegetables"
        case (.fruits, .ru): "Фрукты"
        case (.fruits, .en): "Fruits"
        case (.grains, .ru): "Крупы"
        case (.grains, .en): "Grains"
        case (.bakery, .ru): "Выпечка"
        case (.bakery, .en): "Bakery"
        case (.frozen, .ru): "Заморозка"
        case (.frozen, .en): "Frozen"
        case (.drinks, .ru): "Напитки"
        case (.drinks, .en): "Drinks"
        case (.sauces, .ru): "Соусы"
        case (.sauces, .en): "Sauces"
        case (.other, .ru): "Другое"
        case (.other, .en): "Other"
        }
    }
}
