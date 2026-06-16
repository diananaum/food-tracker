
import SwiftUI
import SwiftData
#if os(iOS)
import UIKit
#endif

private enum AppTab: Hashable {
    case today
    case products
    case recipes
    case settings
}

struct ContentView: View {
    @AppStorage(L10n.defaultLanguageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @State private var isShowingAddProduct = false
    @State private var selectedTab: AppTab = .today

    private var l10n: L10n {
        L10n(appLanguage: L10n.appLanguage(from: appLanguageRawValue))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            selectedTabView

#if os(iOS)
            KeyboardDismissInstaller()
                .frame(width: 0, height: 0)
#endif

            AppTabBar(
                selectedTab: $selectedTab,
                l10n: l10n
            ) {
                isShowingAddProduct = true
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 9)
            .contentShape(Rectangle())
            .onTapGesture {
                dismissKeyboard()
            }
        }
        .sheet(isPresented: $isShowingAddProduct) {
            ProductEditorView(product: nil, l10n: l10n)
        }
    }

    @ViewBuilder
    private var selectedTabView: some View {
        switch selectedTab {
        case .today:
            TodayView(l10n: l10n)
        case .products:
            ProductsView(l10n: l10n)
        case .recipes:
            RecipesView(l10n: l10n)
        case .settings:
            SettingsView(l10n: l10n)
        }
    }
}

private struct TodayView: View {
    let l10n: L10n
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ProductItem.expiryDate, order: .forward) private var products: [ProductItem]
    @State private var productToEdit: ProductItem?

    private var expiredProducts: [ProductItem] {
        products.filter { $0.expiryStatus == .expired }
    }

    private var urgentProducts: [ProductItem] {
        products.filter { $0.expiryStatus == .urgent }
    }

    private var soonProducts: [ProductItem] {
        products.filter { $0.expiryStatus == .soon }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ExpirySummaryRow(
                        expiredCount: expiredProducts.count,
                        urgentCount: urgentProducts.count,
                        soonCount: soonProducts.count,
                        l10n: l10n
                    )
                    .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                }

                ProductSection(
                    title: l10n.t("expired"),
                    products: expiredProducts,
                    l10n: l10n,
                    onEdit: { productToEdit = $0 }
                )
                ProductSection(
                    title: l10n.t("today.tomorrow"),
                    products: urgentProducts,
                    l10n: l10n,
                    onEdit: { productToEdit = $0 }
                )
                ProductSection(
                    title: l10n.t("next.3.days"),
                    products: soonProducts,
                    l10n: l10n,
                    onEdit: { productToEdit = $0 }
                )

                if products.isEmpty {
                    ContentUnavailableView(
                        l10n.t("empty.add.product"),
                        systemImage: "plus.circle",
                        description: Text(l10n.t("empty.add.product.description"))
                    )
                }
            }
            .navigationTitle(l10n.t("app.title"))
            .sheet(item: $productToEdit) { product in
                ProductEditorView(product: product, l10n: l10n)
            }
        }
    }
}

private struct ProductsView: View {
    let l10n: L10n
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ProductItem.expiryDate, order: .forward) private var products: [ProductItem]
    @State private var productToEdit: ProductItem?
    @State private var searchText = ""
    @State private var selectedCategory: ProductCategory?

    private var filteredProducts: [ProductItem] {
        products.filter { product in
            let trimmedSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesSearch = trimmedSearch.isEmpty
            || product.displayName(language: l10n.resolvedLanguage).localizedCaseInsensitiveContains(trimmedSearch)
            || product.name.localizedCaseInsensitiveContains(trimmedSearch)
            || (product.localizedNameRu?.localizedCaseInsensitiveContains(trimmedSearch) ?? false)
            || (product.localizedNameEn?.localizedCaseInsensitiveContains(trimmedSearch) ?? false)
            let matchesCategory = selectedCategory == nil || product.category == selectedCategory
            return matchesSearch && matchesCategory
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker(l10n.t("category"), selection: $selectedCategory) {
                        Text(l10n.t("all")).tag(nil as ProductCategory?)
                        ForEach(ProductCategory.allCases) { category in
                            Label(category.displayName(language: l10n.resolvedLanguage), systemImage: category.systemImage)
                                .tag(category as ProductCategory?)
                        }
                    }
                    .pickerStyle(.menu)
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 4, trailing: 16))

                    ProductSearchField(
                        text: $searchText,
                        placeholder: l10n.t("search.product")
                    )
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 6, trailing: 16))
                }

                Section {
                    ForEach(filteredProducts) { product in
                        ProductListNavigationRow(
                            product: product,
                            l10n: l10n,
                            onEdit: { productToEdit = product }
                        )
                    }

                    if filteredProducts.isEmpty {
                        ContentUnavailableView(
                            searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? l10n.t("no.products") : l10n.t("nothing.found"),
                            systemImage: searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "shippingbox" : "magnifyingglass",
                            description: Text(searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? l10n.t("empty.add.product.description") : l10n.t("search.change"))
                        )
                    }
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
            }
#if os(iOS)
            .listSectionSpacing(.compact)
#endif
            .navigationTitle(l10n.t("products.title"))
            .sheet(item: $productToEdit) { product in
                ProductEditorView(product: product, l10n: l10n)
            }
        }
    }
}

private struct ProductSearchField: View {
    @Binding var text: String
    let placeholder: String
#if os(iOS)
    @FocusState private var isFocused: Bool
#endif

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField(placeholder, text: $text)
#if os(iOS)
                .focused($isFocused)
                .submitLabel(.search)
                .textInputAutocapitalization(.never)
#endif
                .autocorrectionDisabled()
                .onSubmit {
#if os(iOS)
                    isFocused = false
#endif
                    dismissKeyboard()
                }

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct ProductSection: View {
    let title: String
    let products: [ProductItem]
    let l10n: L10n
    let onEdit: (ProductItem) -> Void

    var body: some View {
        if !products.isEmpty {
            Section(title) {
                ForEach(products.prefix(5)) { product in
                    ProductListNavigationRow(
                        product: product,
                        l10n: l10n,
                        onEdit: { onEdit(product) }
                    )
                }
            }
        }
    }
}

private struct AppTabBar: View {
    @Binding var selectedTab: AppTab
    let l10n: L10n
    let onAddProduct: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            AppTabBarItem(
                tab: .today,
                selectedTab: $selectedTab,
                title: l10n.t("tab.today"),
                systemImage: "clock.badge.exclamationmark"
            )

            AppTabBarItem(
                tab: .products,
                selectedTab: $selectedTab,
                title: l10n.t("tab.products"),
                systemImage: "refrigerator"
            )

            Button(action: onAddProduct) {
                Image(systemName: "plus")
                    .font(.system(size: 30, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.primary)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(AppTheme.addButtonGreen))
                    .shadow(color: AppTheme.addButtonGreen.opacity(0.42), radius: 16, x: 0, y: 8)
                    .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 3)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            .accessibilityLabel(l10n.t("add.product"))

            AppTabBarItem(
                tab: .recipes,
                selectedTab: $selectedTab,
                title: l10n.t("tab.recipes"),
                systemImage: "sparkles"
            )

            AppTabBarItem(
                tab: .settings,
                selectedTab: $selectedTab,
                title: l10n.t("tab.settings"),
                systemImage: "gearshape"
            )
        }
        .frame(height: 60)
        .padding(.horizontal, 8)
        .background(AppTheme.tabBarBackground, in: Capsule())
        .overlay {
            Capsule()
                .stroke(.white.opacity(0.72), lineWidth: 1)
        }
    }
}

private struct AppTabBarItem: View {
    let tab: AppTab
    @Binding var selectedTab: AppTab
    let title: String
    let systemImage: String

    private var isSelected: Bool {
        selectedTab == tab
    }

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .regular))
                    .frame(height: 22)

                Text(title)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, 4)
            .background {
                if isSelected {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                }
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

private enum AppTheme {
    static let addButtonGreen = Color(red: 0.26, green: 0.91, blue: 0.36)
#if os(iOS)
    static let tabBarBackground = Color(uiColor: .secondarySystemBackground).opacity(0.96)
#else
    static let tabBarBackground = Color.secondary.opacity(0.18)
#endif
}

#if os(iOS)
private struct KeyboardDismissInstaller: UIViewRepresentable {
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false

        DispatchQueue.main.async {
            context.coordinator.installIfNeeded(from: view)
        }

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            context.coordinator.installIfNeeded(from: uiView)
        }
    }

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.uninstall()
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        private weak var gestureRecognizer: UITapGestureRecognizer?

        func installIfNeeded(from view: UIView) {
            guard gestureRecognizer == nil, let window = view.window else {
                return
            }

            let recognizer = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboardFromTap))
            recognizer.cancelsTouchesInView = false
            recognizer.delegate = self
            window.addGestureRecognizer(recognizer)
            gestureRecognizer = recognizer
        }

        func uninstall() {
            if let gestureRecognizer,
               let view = gestureRecognizer.view {
                view.removeGestureRecognizer(gestureRecognizer)
            }

            gestureRecognizer = nil
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var touchedView: UIView? = touch.view

            while let currentView = touchedView {
                if currentView is UITextField || currentView is UITextView {
                    return false
                }

                if currentView is UIControl {
                    return false
                }

                touchedView = currentView.superview
            }

            return true
        }

        @objc private func dismissKeyboardFromTap() {
            dismissKeyboard()
        }
    }
}
#endif

private func dismissKeyboard() {
#if os(iOS)
    UIApplication.shared.sendAction(
        #selector(UIResponder.resignFirstResponder),
        to: nil,
        from: nil,
        for: nil
    )
#endif
}

private struct ProductUnitOption: Identifiable {
    let id: String
    let ruTitle: String
    let enTitle: String

    func title(language: ResolvedLanguage) -> String {
        language == .ru ? ruTitle : enTitle
    }

    static let all: [ProductUnitOption] = [
        ProductUnitOption(id: "шт", ruTitle: "шт", enTitle: "pcs"),
        ProductUnitOption(id: "упаковка", ruTitle: "упаковка", enTitle: "pack"),
        ProductUnitOption(id: "пакет", ruTitle: "пакет", enTitle: "bag"),
        ProductUnitOption(id: "бутылка", ruTitle: "бутылка", enTitle: "bottle"),
        ProductUnitOption(id: "банка", ruTitle: "банка", enTitle: "can"),
        ProductUnitOption(id: "г", ruTitle: "г", enTitle: "g"),
        ProductUnitOption(id: "кг", ruTitle: "кг", enTitle: "kg"),
        ProductUnitOption(id: "мл", ruTitle: "мл", enTitle: "ml"),
        ProductUnitOption(id: "л", ruTitle: "л", enTitle: "l")
    ]

    static func normalized(_ rawUnit: String) -> String {
        switch rawUnit.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "pcs", "pc", "piece", "pieces", "шт.", "шт":
            return "шт"
        case "pack", "packs", "package", "packages", "упаковка":
            return "упаковка"
        case "bag", "bags", "пакет":
            return "пакет"
        case "bottle", "bottles", "бутылка":
            return "бутылка"
        case "can", "cans", "jar", "банка":
            return "банка"
        case "g", "gr", "gram", "grams", "г", "гр":
            return "г"
        case "kg", "kilogram", "kilograms", "кг":
            return "кг"
        case "ml", "milliliter", "milliliters", "мл":
            return "мл"
        case "l", "lt", "liter", "liters", "л":
            return "л"
        default:
            return "шт"
        }
    }
}

private struct ProductListNavigationRow: View {
    @Environment(\.modelContext) private var modelContext
    let product: ProductItem
    let l10n: L10n
    let onEdit: () -> Void

    var body: some View {
        NavigationLink {
            ProductDetailView(product: product, l10n: l10n)
        } label: {
            ProductRow(product: product, l10n: l10n)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                deleteProduct()
            } label: {
                Label(l10n.t("delete.product"), systemImage: "trash")
            }

            Button {
                onEdit()
            } label: {
                Label(l10n.t("edit"), systemImage: "pencil")
            }
            .tint(.blue)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                deleteProduct()
            } label: {
                Label(l10n.t("used"), systemImage: "checkmark")
            }
            .tint(.green)
        }
    }

    private func deleteProduct() {
        withAnimation {
            NotificationScheduler.shared.removeReminder(for: product)
            modelContext.delete(product)
        }
    }
}

private struct ProductRow: View {
    let product: ProductItem
    let l10n: L10n

    var body: some View {
        HStack(spacing: 12) {
            ProductThumbnailView(
                imageURLString: product.imageURLString,
                photoData: product.photoData,
                category: product.category,
                status: product.expiryStatus
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(product.displayName(language: l10n.resolvedLanguage))
                    .font(.headline)
                Text("\(product.displayQuantity) · \(product.category.displayName(language: l10n.resolvedLanguage))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(product.expiryDate, style: .date)
                    .font(.subheadline.weight(.semibold))
                Text(product.expiryStatus.label(for: product.daysUntilExpiry, l10n: l10n))
                    .font(.caption)
                    .foregroundStyle(product.expiryStatus.tint)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct ProductDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let product: ProductItem
    let l10n: L10n
    @State private var isShowingEditor = false

    var body: some View {
        List {
            Section {
                HStack {
                    Spacer()
                    ProductThumbnailView(
                        imageURLString: product.imageURLString,
                        photoData: product.photoData,
                        category: product.category,
                        status: product.expiryStatus,
                        size: 112
                    )
                    Spacer()
                }
                .padding(.vertical, 8)
            }

            Section {
                LabeledContent(l10n.t("quantity"), value: product.displayQuantity)
                LabeledContent(l10n.t("category"), value: product.category.displayName(language: l10n.resolvedLanguage))
                LabeledContent(l10n.t("expires.on"), value: product.expiryDate.formatted(date: .abbreviated, time: .omitted))
                LabeledContent(l10n.t("status"), value: product.expiryStatus.title(l10n: l10n))
            }

            if !product.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Section(l10n.t("notes")) {
                    Text(product.notes)
                }
            }

            Section {
                Button(role: .destructive) {
                    NotificationScheduler.shared.removeReminder(for: product)
                    modelContext.delete(product)
                    dismiss()
                } label: {
                    Label(l10n.t("delete.product"), systemImage: "trash")
                }
            }
        }
        .navigationTitle(product.displayName(language: l10n.resolvedLanguage))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isShowingEditor = true
                } label: {
                    Label(l10n.t("edit"), systemImage: "pencil")
                }
            }
        }
        .sheet(isPresented: $isShowingEditor) {
            ProductEditorView(product: product, l10n: l10n)
        }
    }
}

private struct ProductEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage("defaultReminderDaysBefore") private var defaultReminderDaysBefore = 2
    @AppStorage("reminderHour") private var reminderHour = 9

    let product: ProductItem?
    let l10n: L10n

    @State private var name = ""
    @State private var localizedNameRu: String?
    @State private var localizedNameEn: String?
    @State private var category = ProductCategory.other
    @State private var quantity = 1.0
    @State private var unit = "шт"
    @State private var expiryDate = Calendar.current.date(byAdding: .day, value: 3, to: .now) ?? .now
    @State private var notes = ""
    @State private var isOpened = false
    @State private var reminderDaysBefore = 2
    @State private var manualBarcode = ""
    @State private var imageURLString: String?
    @State private var photoData: Data?
    @State private var isLookingUpBarcode = false
    @State private var barcodeLookupMessage: String?
    @State private var isShowingExpiryCalendar = false
#if os(iOS)
    @State private var isShowingBarcodeScanner = false
    @State private var isShowingCamera = false
#endif

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Form {
                    Section(l10n.t("scan")) {
#if os(iOS)
                        Button {
                            isShowingBarcodeScanner = true
                        } label: {
                            Label(l10n.t("scan.camera"), systemImage: "barcode.viewfinder")
                        }
#else
                        Label(l10n.t("scan.iphone.only"), systemImage: "barcode.viewfinder")
                            .foregroundStyle(.secondary)
#endif

                        HStack {
                            TextField(l10n.t("barcode.manual"), text: $manualBarcode)
#if os(iOS)
                                .keyboardType(.numberPad)
#endif
                                .textContentType(.oneTimeCode)

                            Button {
                                Task {
                                    await lookupBarcode(manualBarcode)
                                }
                            } label: {
                                if isLookingUpBarcode {
                                    ProgressView()
                                } else {
                                    Image(systemName: "magnifyingglass")
                                }
                            }
                            .buttonStyle(.borderless)
                            .disabled(manualBarcode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLookingUpBarcode)
                        }

                        if let barcodeLookupMessage {
                            Text(barcodeLookupMessage)
                                .font(.footnote)
                                .foregroundStyle(barcodeLookupMessage == l10n.t("lookup.done") ? .green : .red)
                        }
                    }

                    Section {
                        HStack(spacing: 16) {
                            ProductThumbnailView(
                                imageURLString: imageURLString,
                                photoData: photoData,
                                category: category,
                                status: .fresh,
                                size: 80
                            )

                            VStack(alignment: .leading, spacing: 10) {
#if os(iOS)
                                Button {
                                    isShowingCamera = true
                                } label: {
                                    Label(l10n.t("take.photo"), systemImage: "camera")
                                }
                                .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
#else
                                Label(l10n.t("photo.iphone.only"), systemImage: "camera")
                                    .foregroundStyle(.secondary)
#endif

                                if imageURLString != nil || photoData != nil {
                                    Button(role: .destructive) {
                                        imageURLString = nil
                                        photoData = nil
                                    } label: {
                                        Label(l10n.t("delete.photo"), systemImage: "trash")
                                    }
                                }
                            }
                        }
                    } header: {
                        Text(l10n.t("photo"))
                    } footer: {
                        Text(l10n.t("photo.footer"))
                    }

                    Section(l10n.t("product")) {
                        TextField(l10n.t("name"), text: $name)
                            .font(.headline.weight(.semibold))
#if os(iOS)
                            .textInputAutocapitalization(.sentences)
#endif

                        Picker(l10n.t("category"), selection: $category) {
                            ForEach(ProductCategory.allCases) { category in
                                Label(category.displayName(language: l10n.resolvedLanguage), systemImage: category.systemImage)
                                    .tag(category)
                            }
                        }

                        HStack(spacing: 12) {
                            TextField(l10n.t("quantity"), value: $quantity, format: .number)
#if os(iOS)
                                .keyboardType(.decimalPad)
#endif

                            Picker(l10n.t("unit"), selection: $unit) {
                                ForEach(ProductUnitOption.all) { option in
                                    Text(option.title(language: l10n.resolvedLanguage))
                                        .tag(option.id)
                                }
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                            .frame(minWidth: 112, alignment: .trailing)
                        }
                    }

                    Section(l10n.t("expiry")) {
                        Button {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                                isShowingExpiryCalendar = true
                            }
                        } label: {
                            HStack {
                                Text(l10n.t("expires.on"))
                                Spacer()
                                Text(expiryDate.formatted(date: .abbreviated, time: .omitted))
                                    .foregroundStyle(.secondary)
                                Image(systemName: "calendar")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)

                        Stepper(String(format: l10n.t("remind.before"), "\(reminderDaysBefore)"), value: $reminderDaysBefore, in: 0...14)
                    }

                    Section(l10n.t("additional")) {
                        Toggle(l10n.t("opened"), isOn: $isOpened)
                        TextField(l10n.t("notes"), text: $notes, axis: .vertical)
                            .lineLimit(2...5)
                    }
                }

                if isShowingExpiryCalendar {
                    CompactDatePickerPopup(
                        selectedDate: expiryDate,
                        l10n: l10n,
                        onCancel: {
                            withAnimation(.easeOut(duration: 0.18)) {
                                isShowingExpiryCalendar = false
                            }
                        },
                        onConfirm: { selectedDate in
                            expiryDate = selectedDate
                            withAnimation(.easeOut(duration: 0.18)) {
                                isShowingExpiryCalendar = false
                            }
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

#if os(iOS)
                KeyboardDismissInstaller()
                    .frame(width: 0, height: 0)
#endif
            }
            .navigationTitle(product == nil ? l10n.t("new.product") : l10n.t("edit"))
#if os(iOS)
            .fullScreenCover(isPresented: $isShowingBarcodeScanner) {
                BarcodeScannerSheet(l10n: l10n) { barcode in
                    manualBarcode = barcode
                    Task {
                        await lookupBarcode(barcode)
                    }
                }
            }

            .sheet(isPresented: $isShowingCamera) {
                ProductPhotoCaptureView { data in
                    photoData = data
                }
                .ignoresSafeArea()
            }
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.t("cancel")) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.t("save")) {
                        saveProduct()
                    }
                    .disabled(!canSave)
                }
            }
            .onAppear(perform: loadProduct)
        }
    }

    private func loadProduct() {
        guard let product else {
            reminderDaysBefore = defaultReminderDaysBefore
            unit = "шт"
            return
        }

        name = product.displayName(language: l10n.resolvedLanguage)
        localizedNameRu = product.localizedNameRu
        localizedNameEn = product.localizedNameEn
        category = product.category
        quantity = product.quantity
        unit = ProductUnitOption.normalized(product.unit)
        expiryDate = product.expiryDate
        notes = product.notes
        isOpened = product.isOpened
        reminderDaysBefore = product.reminderDaysBefore
        imageURLString = product.imageURLString
        photoData = product.photoData
    }

    private func saveProduct() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var savedNameRu = localizedNameRu
        var savedNameEn = localizedNameEn

        switch l10n.resolvedLanguage {
        case .ru:
            savedNameRu = trimmedName
        case .en:
            savedNameEn = trimmedName
        }

        if let product {
            product.name = trimmedName
            product.localizedNameRu = savedNameRu
            product.localizedNameEn = savedNameEn
            product.category = category
            product.quantity = quantity
            product.unit = unit
            product.expiryDate = expiryDate
            product.notes = notes
            product.isOpened = isOpened
            product.reminderDaysBefore = reminderDaysBefore
            product.imageURLString = imageURLString
            product.photoData = photoData
            product.updatedAt = .now
            NotificationScheduler.shared.scheduleExpiryReminder(for: product, reminderHour: reminderHour)
        } else {
            let newProduct = ProductItem(
                name: trimmedName,
                localizedNameRu: savedNameRu,
                localizedNameEn: savedNameEn,
                category: category,
                quantity: quantity,
                unit: unit,
                expiryDate: expiryDate,
                notes: notes,
                isOpened: isOpened,
                reminderDaysBefore: reminderDaysBefore,
                imageURLString: imageURLString,
                photoData: photoData
            )
            modelContext.insert(newProduct)
            NotificationScheduler.shared.scheduleExpiryReminder(for: newProduct, reminderHour: reminderHour)
        }

        dismiss()
    }

    private func lookupBarcode(_ barcode: String) async {
        let trimmedBarcode = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedBarcode.isEmpty else {
            return
        }

        isLookingUpBarcode = true
        barcodeLookupMessage = nil

        do {
            let scannedProduct = try await OpenFoodFactsService().product(
                for: trimmedBarcode,
                language: l10n.resolvedLanguage
            )
            applyScannedProduct(scannedProduct)
            barcodeLookupMessage = l10n.t("lookup.done")
        } catch {
            barcodeLookupMessage = localizedBarcodeError(error)
        }

        isLookingUpBarcode = false
    }

    private func applyScannedProduct(_ scannedProduct: ScannedProductInfo) {
        name = scannedProduct.name
        localizedNameRu = scannedProduct.nameRu
        localizedNameEn = scannedProduct.nameEn
        category = scannedProduct.category
        manualBarcode = scannedProduct.barcode
        imageURLString = scannedProduct.imageURL?.absoluteString

        if let parsedQuantity = QuantityParser.parse(scannedProduct.quantityText) {
            quantity = parsedQuantity.value
            unit = ProductUnitOption.normalized(parsedQuantity.unit)
        }

        let scannedNotes = localizedScanNotes(for: scannedProduct)
        if notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            notes = scannedNotes
        } else if !notes.contains(scannedProduct.barcode) {
            notes += "\n\(scannedNotes)"
        }
    }

    private func localizedScanNotes(for scannedProduct: ScannedProductInfo) -> String {
        var parts = ["\(l10n.t("barcode")): \(scannedProduct.barcode)"]

        if !scannedProduct.brands.isEmpty {
            parts.append("\(l10n.t("brand")): \(scannedProduct.brands)")
        }

        return parts.joined(separator: "\n")
    }

    private func localizedBarcodeError(_ error: Error) -> String {
        guard let openFoodFactsError = error as? OpenFoodFactsError else {
            return error.localizedDescription
        }

        switch openFoodFactsError {
        case .invalidBarcode:
            return l10n.t("barcode.invalid")
        case .productNotFound:
            return l10n.t("product.not.found")
        case .badServerResponse:
            return l10n.t("server.error")
        }
    }
}

private struct RecipesView: View {
    let l10n: L10n
    @Query(sort: \ProductItem.expiryDate, order: .forward) private var products: [ProductItem]
    @AppStorage("recipePreferences") private var recipePreferences = ""
    @AppStorage("recipeBackendURL") private var recipeBackendURL = ""
    @State private var recipes: [RecipeSuggestion] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedProductIDs: Set<UUID> = []

    private var candidateProducts: [ProductItem] {
        products.sorted { $0.expiryDate < $1.expiryDate }
    }

    private var selectedProducts: [ProductItem] {
        candidateProducts.filter { selectedProductIDs.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField(l10n.t("recipes.preferences"), text: $recipePreferences, axis: .vertical)
                        .lineLimit(2...4)

                    Button {
                        Task {
                            await generateRecipes()
                        }
                    } label: {
                        Label(isLoading ? l10n.t("making.ideas") : l10n.t("suggest.recipes"), systemImage: "sparkles")
                    }
                    .disabled(selectedProducts.isEmpty || isLoading)
                } footer: {
                    Text(recipeBackendURL.isEmpty ? l10n.t("recipe.footer.local") : l10n.t("recipe.footer.backend"))
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }

                Section(l10n.t("use.first")) {
                    ForEach(candidateProducts) { product in
                        SelectableProductRow(
                            product: product,
                            isSelected: selectedProductIDs.contains(product.id),
                            l10n: l10n
                        ) {
                            toggleSelection(for: product)
                        }
                    }
                }

                ForEach(recipes) { recipe in
                    RecipeCard(recipe: recipe, l10n: l10n)
                }

                if candidateProducts.isEmpty {
                    ContentUnavailableView(
                        l10n.t("no.urgent.products"),
                        systemImage: "checkmark.circle",
                        description: Text(l10n.t("no.urgent.description"))
                    )
                }
            }
            .navigationTitle(l10n.t("tab.recipes"))
            .onAppear {
                if selectedProductIDs.isEmpty {
                    let urgentProducts = candidateProducts.filter { $0.daysUntilExpiry <= 5 }
                    selectedProductIDs = Set((urgentProducts.isEmpty ? candidateProducts : urgentProducts).map(\.id))
                }
            }
        }
    }

    private func toggleSelection(for product: ProductItem) {
        if selectedProductIDs.contains(product.id) {
            selectedProductIDs.remove(product.id)
        } else {
            selectedProductIDs.insert(product.id)
        }
    }

    private func generateRecipes() async {
        isLoading = true
        errorMessage = nil

        do {
            recipes = try await RecipeService().generateRecipes(
                from: selectedProducts,
                preferences: recipePreferences,
                backendURLString: recipeBackendURL,
                language: l10n.resolvedLanguage
            )
        } catch {
            errorMessage = localizedRecipeError(error)
        }

        isLoading = false
    }

    private func localizedRecipeError(_ error: Error) -> String {
        guard let recipeServiceError = error as? RecipeServiceError else {
            return error.localizedDescription
        }

        switch recipeServiceError {
        case .invalidURL:
            return l10n.t("invalid.backend.url")
        case .badServerResponse:
            return l10n.t("bad.backend.response")
        }
    }
}

private struct SelectableProductRow: View {
    let product: ProductItem
    let isSelected: Bool
    let l10n: L10n
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .blue : .secondary)
                    .frame(width: 28)

                ProductRow(product: product, l10n: l10n)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(product.displayName(language: l10n.resolvedLanguage))
        .accessibilityValue(isSelected ? l10n.t("selected") : l10n.t("not.selected"))
    }
}

private struct RecipeCard: View {
    let recipe: RecipeSuggestion
    let l10n: L10n

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(recipe.title)
                        .font(.headline)
                    Spacer()
                    Label(String(format: l10n.t("minutes"), "\(recipe.estimatedMinutes)"), systemImage: "timer")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(l10n.t("ingredients"))
                        .font(.subheadline.weight(.semibold))
                    Text(recipe.ingredients.joined(separator: ", "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(l10n.t("steps"))
                        .font(.subheadline.weight(.semibold))
                    ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                        Text("\(index + 1). \(step)")
                            .font(.subheadline)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }
}

private struct SettingsView: View {
    let l10n: L10n
    @AppStorage(L10n.defaultLanguageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage("defaultReminderDaysBefore") private var defaultReminderDaysBefore = 2
    @AppStorage("reminderHour") private var reminderHour = 9
    @AppStorage("recipeBackendURL") private var recipeBackendURL = ""
    @AppStorage("recipePreferences") private var recipePreferences = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(l10n.t("language")) {
                    Picker(l10n.t("language.app"), selection: $appLanguageRawValue) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.displayName(in: l10n.resolvedLanguage))
                                .tag(language.rawValue)
                        }
                    }
                }

                Section(l10n.t("notifications")) {
                    Stepper(String(format: l10n.t("remind.before"), "\(defaultReminderDaysBefore)"), value: $defaultReminderDaysBefore, in: 0...14)
                    Stepper(String(format: l10n.t("reminder.time"), "\(reminderHour)"), value: $reminderHour, in: 6...22)

                    Button {
                        Task {
                            await NotificationScheduler.shared.requestPermissionIfNeeded()
                        }
                    } label: {
                        Label(l10n.t("allow.notifications"), systemImage: "bell.badge")
                    }
                }

                Section {
                    TextField(l10n.t("backend.url"), text: $recipeBackendURL)
#if os(iOS)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
#endif
                        .autocorrectionDisabled()

                    TextField(l10n.t("food.preferences"), text: $recipePreferences, axis: .vertical)
                        .lineLimit(2...5)
                } header: {
                    Text(l10n.t("ai.recipes"))
                } footer: {
                    Text(l10n.t("ai.footer"))
                }
            }
            .navigationTitle(l10n.t("tab.settings"))
        }
    }
}

private struct CompactDatePickerPopup: View {
    @State private var draftDate: Date
    let l10n: L10n
    let onCancel: () -> Void
    let onConfirm: (Date) -> Void

    init(
        selectedDate: Date,
        l10n: L10n,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping (Date) -> Void
    ) {
        _draftDate = State(initialValue: selectedDate)
        self.l10n = l10n
        self.onCancel = onCancel
        self.onConfirm = onConfirm
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)

            VStack(spacing: 0) {
                DatePicker(
                    l10n.t("expires.on"),
                    selection: $draftDate,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .labelsHidden()
                .padding(.top, 12)
                .padding(.horizontal, 12)

                Divider()

                HStack(spacing: 0) {
                    Button(l10n.t("cancel")) {
                        onCancel()
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)

                    Divider()
                        .frame(height: 48)

                    Button(l10n.t("ok")) {
                        onConfirm(draftDate)
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
            }
            .frame(maxWidth: 360)
            .fixedSize(horizontal: false, vertical: true)
            .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: .black.opacity(0.18), radius: 24, x: 0, y: 12)
            .padding(.horizontal, 24)
        }
        .zIndex(10)
    }
}

private struct ExpirySummaryRow: View {
    let expiredCount: Int
    let urgentCount: Int
    let soonCount: Int
    let l10n: L10n

    var body: some View {
        HStack(spacing: 12) {
            SummaryTile(title: l10n.t("expired"), count: expiredCount, color: .red)
            SummaryTile(title: l10n.t("urgent"), count: urgentCount, color: .orange)
            SummaryTile(title: l10n.t("soon"), count: soonCount, color: .yellow)
        }
        .padding(.vertical, 6)
    }
}

private struct SummaryTile: View {
    let title: String
    let count: Int
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(count)")
                .font(.title2.weight(.bold))
                .monospacedDigit()
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }
}

extension ExpiryStatus {
    var tint: Color {
        switch self {
        case .expired:
            .red
        case .urgent:
            .orange
        case .soon:
            .yellow
        case .fresh:
            .green
        }
    }

    func title(l10n: L10n) -> String {
        switch self {
        case .expired:
            l10n.t("expired")
        case .urgent:
            l10n.t("urgent")
        case .soon:
            l10n.t("soon")
        case .fresh:
            l10n.t("fresh")
        }
    }

    func label(for days: Int, l10n: L10n) -> String {
        switch self {
        case .expired:
            return String(format: l10n.t("days.ago"), "\(abs(days))")
        case .urgent where days == 0:
            return l10n.t("today")
        case .urgent:
            return l10n.t("tomorrow")
        case .soon:
            return String(format: l10n.t("in.days"), "\(days)")
        case .fresh:
            return String(format: l10n.t("in.days"), "\(days)")
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: ProductItem.self, inMemory: true)
}
