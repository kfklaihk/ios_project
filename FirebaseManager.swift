import Foundation
import FirebaseDatabase
import FirebaseCore

class FirebaseManager: ObservableObject {
    @Published var products: [Product] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let database = Database.database().reference()
    
    init() {
        fetchProducts()
    }
    
    func fetchProducts() {
        isLoading = true
        errorMessage = nil

        database.child("productinfo").observe(.value) { [weak self] snapshot in
            #if DEBUG
            print("[Firebase] .value observed at /productinfo — exists=\(snapshot.exists())")
            print("[Firebase] raw snapshot.value=\(String(describing: snapshot.value))")
            print("[Firebase] children count=\((snapshot.children.allObjects as? [DataSnapshot])?.count ?? 0)")
            #endif
            var loadedProducts: [Product] = []

            // Preferred path: iterate children snapshots
            if let children = snapshot.children.allObjects as? [DataSnapshot] {
                #if DEBUG
                print("[Firebase] Iterating \(children.count) children under /productinfo ...")
                #endif
                for child in children {
                    if let dict = child.value as? [String: Any] {
                        var enriched = dict
                        // If id is missing inside dict, use the snapshot key
                        if enriched["id"] == nil {
                            enriched["id"] = child.key
                        }
                        if let product = Self.parseProduct(from: enriched) {
                            loadedProducts.append(product)
                            #if DEBUG
                            print("[Firebase] Parsed product — id=\(product.id), name=\(product.productName), category=\(product.productCategory), price=\(product.price)")
                            #endif
                        }
                    } else {
                        #if DEBUG
                        print("[Firebase] Child \(child.key) is not a dictionary: \(String(describing: child.value))")
                        #endif
                    }
                }
            } else if let array = snapshot.value as? [[String: Any]] {
                // Fallback: root is an array of dictionaries
                #if DEBUG
                print("[Firebase] Root is an array with count=\(array.count)")
                #endif
                for dict in array {
                    if let product = Self.parseProduct(from: dict) {
                        loadedProducts.append(product)
                        #if DEBUG
                        print("[Firebase] Parsed product (array) — id=\(product.id), name=\(product.productName)")
                        #endif
                    }
                }
            } else {
                #if DEBUG
                print("[Firebase] snapshot.value is neither children dicts nor array — type=\(type(of: snapshot.value))")
                #endif
            }

            DispatchQueue.main.async {
                self?.isLoading = false
                self?.products = loadedProducts
                if loadedProducts.isEmpty && !snapshot.exists() {
                    self?.errorMessage = "No data found"
                    #if DEBUG
                    print("[Firebase] No data found at /productinfo")
                    #endif
                } else {
                    self?.errorMessage = nil
                }
                #if DEBUG
                print("[Firebase] Loaded products count=\(loadedProducts.count)")
                #endif
            }
        } withCancel: { [weak self] error in
            DispatchQueue.main.async {
                self?.isLoading = false
                self?.errorMessage = "Failed to fetch products: \(error.localizedDescription)"
                #if DEBUG
                print("[Firebase] Error fetching /productinfo: \(error.localizedDescription)")
                #endif
            }
        }
    }

    // MARK: - Parsing Helpers
    private static func parseProduct(from dict: [String: Any]) -> Product? {
        // id is expected to be a String, but accept Int/Double and stringify
        var idString: String = ""
        if let s = dict["id"] as? String {
            idString = s
        }
        
        let category = (dict["product category"] as? String)
            ?? (dict["productCategory"] as? String)
            ?? ""
        let name = (dict["product name"] as? String)
            ?? (dict["productName"] as? String)
            ?? ""
        let shortDesc = (dict["short description"] as? String)
            ?? (dict["shortDescription"] as? String)
            ?? ""
        let spec = (dict["specification"] as? String) ?? ""
        let photo = (dict["photo link"] as? String)
            ?? (dict["photoLink"] as? String)
            ?? ""

        // Price can be Double, Int, or String in RTDB
        var price: String = ""
        if let p = dict["price"] as? String {
            price = p
        }
        

        return Product(
            id: idString,
            productCategory: category,
            productName: name,
            price: price,
            shortDescription: shortDesc,
            specification: spec,
            photoLink: photo
        )
    }
}
