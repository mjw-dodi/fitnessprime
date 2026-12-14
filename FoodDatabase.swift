import Foundation

// MARK: - Food Database
struct FoodDatabase {
    
    static let proteins: [Food] = [
        Food(name: "Grilled Chicken Breast", serving: "4 oz", category: .protein, quality: .excellent),
        Food(name: "Salmon Fillet", serving: "4 oz", category: .protein, quality: .excellent),
        Food(name: "Eggs", serving: "2 large", category: .protein, quality: .excellent),
        Food(name: "Greek Yogurt", serving: "1 cup", category: .protein, quality: .excellent),
        Food(name: "Lean Ground Beef", serving: "4 oz", category: .protein, quality: .good),
        Food(name: "Turkey Breast", serving: "4 oz", category: .protein, quality: .excellent),
        Food(name: "Tuna", serving: "3 oz can", category: .protein, quality: .excellent),
        Food(name: "Cottage Cheese", serving: "1 cup", category: .protein, quality: .good),
        Food(name: "Protein Shake", serving: "1 scoop + water", category: .protein, quality: .good),
        Food(name: "Tofu", serving: "4 oz", category: .protein, quality: .good),
    ]
    
    static let carbs: [Food] = [
        Food(name: "Brown Rice", serving: "1 cup cooked", category: .carbs, quality: .excellent),
        Food(name: "Sweet Potato", serving: "1 medium", category: .carbs, quality: .excellent),
        Food(name: "Oatmeal", serving: "1 cup cooked", category: .carbs, quality: .excellent),
        Food(name: "Quinoa", serving: "1 cup cooked", category: .carbs, quality: .excellent),
        Food(name: "Whole Wheat Bread", serving: "2 slices", category: .carbs, quality: .good),
        Food(name: "Banana", serving: "1 medium", category: .carbs, quality: .good),
        Food(name: "Apple", serving: "1 medium", category: .carbs, quality: .excellent),
        Food(name: "Berries", serving: "1 cup", category: .carbs, quality: .excellent),
        Food(name: "White Rice", serving: "1 cup cooked", category: .carbs, quality: .moderate),
        Food(name: "Pasta", serving: "1 cup cooked", category: .carbs, quality: .moderate),
    ]
    
    static let fats: [Food] = [
        Food(name: "Avocado", serving: "1/2 medium", category: .fats, quality: .excellent),
        Food(name: "Olive Oil", serving: "1 tbsp", category: .fats, quality: .excellent),
        Food(name: "Almonds", serving: "1 oz (23 nuts)", category: .fats, quality: .excellent),
        Food(name: "Walnuts", serving: "1 oz", category: .fats, quality: .excellent),
        Food(name: "Peanut Butter", serving: "2 tbsp", category: .fats, quality: .good),
        Food(name: "Cheese", serving: "1 oz", category: .fats, quality: .moderate),
        Food(name: "Butter", serving: "1 tbsp", category: .fats, quality: .moderate),
    ]
    
    static let vegetables: [Food] = [
        Food(name: "Broccoli", serving: "1 cup", category: .vegetables, quality: .excellent),
        Food(name: "Spinach", serving: "2 cups raw", category: .vegetables, quality: .excellent),
        Food(name: "Bell Peppers", serving: "1 medium", category: .vegetables, quality: .excellent),
        Food(name: "Carrots", serving: "1 cup", category: .vegetables, quality: .good),
        Food(name: "Tomatoes", serving: "1 medium", category: .vegetables, quality: .good),
        Food(name: "Cauliflower", serving: "1 cup", category: .vegetables, quality: .excellent),
        Food(name: "Asparagus", serving: "6 spears", category: .vegetables, quality: .excellent),
        Food(name: "Green Beans", serving: "1 cup", category: .vegetables, quality: .good),
    ]
    
    static let snacks: [Food] = [
        Food(name: "Mixed Nuts", serving: "1 oz", category: .snacks, quality: .good),
        Food(name: "Protein Bar", serving: "1 bar", category: .snacks, quality: .moderate),
        Food(name: "Cheese Stick", serving: "1 stick", category: .snacks, quality: .moderate),
        Food(name: "Dark Chocolate", serving: "1 oz", category: .snacks, quality: .moderate),
        Food(name: "Popcorn", serving: "3 cups", category: .snacks, quality: .good),
        Food(name: "Hummus & Veggies", serving: "1/4 cup + veggies", category: .snacks, quality: .excellent),
    ]
    
    static func allFoods() -> [Food] {
        proteins + carbs + fats + vegetables + snacks
    }
    
    static func foods(for category: FoodCategory) -> [Food] {
        switch category {
        case .protein: return proteins
        case .carbs: return carbs
        case .fats: return fats
        case .vegetables: return vegetables
        case .snacks: return snacks
        }
    }
    
    static func quickAddFoods() -> [Food] {
        [
            proteins[0], // Chicken
            proteins[2], // Eggs
            carbs[2],    // Oatmeal
            carbs[5],    // Banana
            vegetables[0], // Broccoli
            vegetables[1], // Spinach
            snacks[0],   // Mixed Nuts
        ]
    }
}
