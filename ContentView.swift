import SwiftUI

struct ContentView: View {
    @StateObject private var firebaseManager = FirebaseManager()

    // Search header state (root page)
    @State private var nameQuery: String = ""
    @State private var descriptionQuery: String = ""
    @State private var lastSearchedName: String = ""
    @State private var lastSearchedDescription: String = ""
    @State private var showingCategories: Bool = true

    private var categories: [String] {
        Array(Set(firebaseManager.products.map { $0.productCategory })).sorted()
    }

    private var searchedProducts: [Product] {
        filterProducts(products: firebaseManager.products,
                       nameQuery: lastSearchedName,
                       descriptionQuery: lastSearchedDescription)
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                SearchHeaderView(
                    nameQuery: $nameQuery,
                    descriptionQuery: $descriptionQuery,
                    onSearch: {
                        lastSearchedName = nameQuery
                        lastSearchedDescription = descriptionQuery
                        showingCategories = false
                    },
                    onBrowseCategories: {
                        showingCategories = true
                    }
                )
                Divider()
                Group {
                    if firebaseManager.isLoading {
                        ProgressView("Loading products...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    } else if let error = firebaseManager.errorMessage {
                        Text("Error: \(error)")
                            .foregroundColor(.red)
                            .padding()
                        Spacer()
                    } else {
                        if showingCategories {
                            CategoryListView(categories: categories, products: firebaseManager.products)
                        } else {
                            ProductListView(title: "Search Results",
                                            products: searchedProducts,
                                            allProductsForDetailSearch: firebaseManager.products,
                                            categories: categories)
                        }
                    }
                }
            }
            .navigationBarTitle("Kevin Trading Co")
        }
    }

    // MARK: - Filtering Helpers
    private func filterProducts(products: [Product], nameQuery: String, descriptionQuery: String) -> [Product] {
        let normalizedNameQuery = normalizeForSearch(nameQuery)
        let normalizedDescQuery = normalizeForSearch(descriptionQuery)

        return products.filter { product in
            let matchesName: Bool = {
                if normalizedNameQuery.isEmpty { return true }
                return normalizeForSearch(product.productName).contains(normalizedNameQuery)
            }()

            let matchesDesc: Bool = {
                if normalizedDescQuery.isEmpty { return true }
                return normalizeForSearch(product.shortDescription).contains(normalizedDescQuery)
            }()

            return matchesName && matchesDesc
        }
    }

    private func normalizeForSearch(_ text: String) -> String {
        text
            .lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined()
    }
}

// MARK: - Reusable Views
struct SearchHeaderView: View {
    @Binding var nameQuery: String
    @Binding var descriptionQuery: String
    var onSearch: () -> Void
    var onBrowseCategories: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Two search boxes with labels beside
            HStack(alignment: .center, spacing: 12) {
                HStack {
                    Text("Name:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    TextField("Search by product name", text: $nameQuery)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                HStack {
                    Text("Description:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    TextField("Search by short description", text: $descriptionQuery)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
            }
            // Action buttons (vertical as specified)
            VStack(spacing: 8) {
                Button(action: onSearch) {
                    Label("Search", systemImage: "magnifyingglass")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button(action: onBrowseCategories) {
                    Label("Browse Categories", systemImage: "square.grid.2x2")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.top, 2)
        }
        .padding()
    }
}

struct CategoryListView: View {
    let categories: [String]
    let products: [Product]

    var body: some View {
        List(categories, id: \.self) { category in
            NavigationLink(destination: CategoryProductsView(category: category, products: products, categories: categories)) {
                HStack(spacing: 12) {
                    Image(systemName: iconName(for: category))
                        .foregroundColor(.blue)
                    Text(category)
                        .font(.body)
                }
                .padding(.vertical, 6)
            }
        }
        .listStyle(.plain)
    }

    private func iconName(for category: String) -> String {
        let key = category.lowercased()
        switch key {
        case _ where key.contains("electr"): return "desktopcomputer"
        case _ where key.contains("food") || key.contains("groc"): return "cart.fill"
        case _ where key.contains("toy"): return "gamecontroller.fill"
        case _ where key.contains("clo") || key.contains("apparel"): return "tshirt.fill"
        case _ where key.contains("home"): return "house.fill"
        default: return "tag.fill"
        }
    }
}

struct ProductListView: View {
    let title: String
    let products: [Product]
    let allProductsForDetailSearch: [Product]
    let categories: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if products.isEmpty {
                Text("No items found")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                List(products) { product in
                    NavigationLink(destination: ProductDetailView(product: product, allProducts: allProductsForDetailSearch, categories: categories)) {
                        ProductRowCompact(product: product)
                    }
                }
                .listStyle(.plain)
            }
        }
    }
}

struct CategoryProductsView: View {
    let category: String
    let products: [Product]
    let categories: [String]

    @Environment(\.presentationMode) private var presentationMode
    @State private var nameQuery: String = ""
    @State private var descriptionQuery: String = ""
    @State private var lastSearchedName: String = ""
    @State private var lastSearchedDescription: String = ""
    @State private var showingCategoryItems: Bool = true
    @State private var showingCategories: Bool = false

    private var categoryProducts: [Product] {
        products.filter { $0.productCategory == category }
    }

    private var searchedProducts: [Product] {
        filterProducts(products: products, nameQuery: lastSearchedName, descriptionQuery: lastSearchedDescription)
    }

    var body: some View {
        VStack(spacing: 0) {
            SearchHeaderView(
                nameQuery: $nameQuery,
                descriptionQuery: $descriptionQuery,
                onSearch: {
                    lastSearchedName = nameQuery
                    lastSearchedDescription = descriptionQuery
                    showingCategoryItems = true
                    showingCategories = false
                },
                onBrowseCategories: {
                    showingCategoryItems = false
                    showingCategories = true
                }
            )
            Divider()
            Group {
                if showingCategoryItems {
                    ProductListView(title: category, products: categoryProducts, allProductsForDetailSearch: products, categories: categories)
                } else  if showingCategories {
                    CategoryListView(categories: categories, products: products)
                } else {
                    ProductListView(title: "Search Results", products: searchedProducts, allProductsForDetailSearch: products, categories: categories)
                }
            }
        }
        .navigationBarTitle("Kevin Trading Co")
    }

    private func filterProducts(products: [Product], nameQuery: String, descriptionQuery: String) -> [Product] {
        func normalize(_ text: String) -> String {
            text.lowercased().components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined()
        }
        let n = normalize(nameQuery)
        let d = normalize(descriptionQuery)
        return products.filter { product in
            let nameOk = n.isEmpty || normalize(product.productName).contains(n)
            let descOk = d.isEmpty || normalize(product.shortDescription).contains(d)
            return nameOk && descOk
        }
    }
}

struct ProductRowCompact: View {
    let product: Product

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: URL(string: product.photoLink)) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Color.gray.opacity(0.2)
            }
            .frame(width: 56, height: 56)
            .clipped()
            .cornerRadius(6)

            VStack(alignment: .leading, spacing: 4) {
                Text(product.productName)
                    .font(.headline)
                    .lineLimit(2)
                HStack {
                    Text(product.productCategory)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(product.price)
                        .font(.subheadline)
                        .foregroundColor(.green)
                }
            }
        }
        .padding(.vertical, 6)
    }
}

struct ProductDetailView: View {
    let product: Product
    let allProducts: [Product]
    let categories: [String]
    @Environment(\.presentationMode) private var presentationMode

    @State private var nameQuery: String = ""
    @State private var descriptionQuery: String = ""
    @State private var lastSearchedName: String = ""
    @State private var lastSearchedDescription: String = ""
    @State private var showingSearchResults: Bool = false
    @State private var showingCategories: Bool = false

    private var searchedProducts: [Product] {
        func normalize(_ text: String) -> String {
            text.lowercased().components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined()
        }
        let n = normalize(lastSearchedName)
        let d = normalize(lastSearchedDescription)
        return allProducts.filter { p in
            let nameOk = n.isEmpty || normalize(p.productName).contains(n)
            let descOk = d.isEmpty || normalize(p.shortDescription).contains(d)
            return nameOk && descOk
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            SearchHeaderView(
                nameQuery: $nameQuery,
                descriptionQuery: $descriptionQuery,
                onSearch: {
                    lastSearchedName = nameQuery
                    lastSearchedDescription = descriptionQuery
                    showingSearchResults = true
                    showingCategories = false
                },
                onBrowseCategories: {
                    showingCategories = true
                    showingSearchResults = false
                                    
                                         
                                     
                }
            )
            Divider()
            if showingSearchResults {
                ProductListView(title: "Search Results", products: searchedProducts, allProductsForDetailSearch: allProducts, categories: categories)
            } else  if showingCategories {
                CategoryListView(categories: categories, products: allProducts)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Image
                        AsyncImage(url: URL(string: product.photoLink)) { image in
                            image.resizable().aspectRatio(contentMode: .fit)
                        } placeholder: {
                            Color.gray.opacity(0.2)
                                .frame(height: 200)
                        }
                        .cornerRadius(10)

                        Text(product.productName)
                            .font(.title2)
                            .fontWeight(.semibold)
                        Text(product.price)
                            .font(.title3)
                            .foregroundColor(.green)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Short Description")
                                .font(.headline)
                            Text(product.shortDescription)
                            Text("Specification")
                                .font(.headline)
                            Text(product.specification)
                        }

                      
                    }
                    .padding()
                }
            }
        }
        .navigationBarTitle("Kevin Trading Co")
    }
}

// MARK: - Preview
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
