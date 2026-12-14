import Foundation

// MARK: - Food catalog (built-in foods with calories and macros)

enum FoodGroup: String, Codable, CaseIterable, Identifiable {
    case protein = "Meat, fish & protein"
    case dairy = "Dairy & eggs"
    case grains = "Grains & starches"
    case fruit = "Fruit"
    case vegetables = "Vegetables"
    case fats = "Fats, nuts & seeds"
    case meals = "Meals"
    case snacks = "Snacks & sweets"
    case extras = "Sauces & extras"
    case drinks = "Drinks"
    case runFuel = "Run fuel"
    case custom = "My foods"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .protein: return "🍗"
        case .dairy: return "🥚"
        case .grains: return "🍚"
        case .fruit: return "🍎"
        case .vegetables: return "🥦"
        case .fats: return "🥑"
        case .meals: return "🍽️"
        case .snacks: return "🍪"
        case .extras: return "🍯"
        case .drinks: return "☕️"
        case .runFuel: return "🏃"
        case .custom: return "⭐️"
        }
    }
}

/// One food, with nutrition per the stated serving.
struct FoodItem: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var serving: String
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var group: FoodGroup
}

enum FoodCatalog {
    private static func f(_ name: String, _ serving: String, _ calories: Double, _ protein: Double,
                          _ carbs: Double, _ fat: Double, _ group: FoodGroup) -> FoodItem {
        FoodItem(id: "cat:" + name, name: name, serving: serving, calories: calories,
                 protein: protein, carbs: carbs, fat: fat, group: group)
    }

    static let all: [FoodItem] = protein + dairy + grains + fruit + vegetables + fats + meals + snacks + extras + drinks + runFuel

    static func foods(in group: FoodGroup) -> [FoodItem] {
        all.filter { $0.group == group }
    }

    /// Every word of the query must appear in the name, so "chicken cooked" finds "Chicken breast, cooked".
    static func search(_ query: String, in foods: [FoodItem]) -> [FoodItem] {
        let words = query.lowercased().split(separator: " ").map(String.init)
        guard !words.isEmpty else { return foods }
        let matches = foods.filter { food in
            let name = food.name.lowercased()
            return words.allSatisfy { name.contains($0) }
        }
        // Names that start with the query come first.
        let first = words[0]
        return matches.sorted { a, b in
            let aStarts = a.name.lowercased().hasPrefix(first)
            let bStarts = b.name.lowercased().hasPrefix(first)
            return aStarts == bStarts ? a.name < b.name : aStarts
        }
    }

    // Values are typical figures per serving: calories, protein g, carbs g, fat g.

    private static let protein: [FoodItem] = [
        f("Chicken breast, cooked", "4 oz", 187, 35, 0, 4, .protein),
        f("Chicken thigh, skinless, cooked", "4 oz", 202, 28, 0, 9, .protein),
        f("Rotisserie chicken, with skin", "4 oz", 215, 26, 0, 12, .protein),
        f("Turkey breast, roasted", "4 oz", 153, 34, 0, 1, .protein),
        f("Ground turkey, 93% lean, cooked", "4 oz", 241, 31, 0, 13, .protein),
        f("Ground beef, 90% lean, cooked", "4 oz", 245, 30, 0, 13, .protein),
        f("Ground beef, 80% lean, cooked", "4 oz", 307, 30, 0, 20, .protein),
        f("Sirloin steak, cooked", "4 oz", 230, 33, 0, 10, .protein),
        f("Ribeye steak, cooked", "4 oz", 330, 27, 0, 24, .protein),
        f("Pork tenderloin, cooked", "4 oz", 162, 30, 0, 4, .protein),
        f("Pork chop, cooked", "4 oz", 220, 30, 0, 10, .protein),
        f("Lamb, cooked", "4 oz", 250, 29, 0, 14, .protein),
        f("Bacon", "2 slices", 90, 6, 0, 7, .protein),
        f("Ham, deli sliced", "2 oz", 60, 10, 1, 2, .protein),
        f("Turkey, deli sliced", "2 oz", 60, 10, 2, 1, .protein),
        f("Chicken sausage", "1 link", 130, 13, 2, 8, .protein),
        f("Italian sausage, pork", "1 link", 285, 16, 3, 23, .protein),
        f("Salmon, cooked", "4 oz", 233, 25, 0, 14, .protein),
        f("Tuna, canned in water", "1 can (5 oz), drained", 120, 26, 0, 1, .protein),
        f("Shrimp, cooked", "4 oz", 112, 27, 0, 0, .protein),
        f("Cod, cooked", "4 oz", 119, 26, 0, 1, .protein),
        f("Tilapia, cooked", "4 oz", 145, 30, 0, 3, .protein),
        f("Sardines, canned in oil", "1 can (3.75 oz)", 190, 23, 0, 11, .protein),
        f("Tofu, firm", "4 oz", 110, 12, 3, 6, .protein),
        f("Tempeh", "4 oz", 220, 23, 9, 12, .protein),
        f("Black beans, cooked", "1/2 cup", 114, 8, 20, 0.5, .protein),
        f("Chickpeas, cooked", "1/2 cup", 135, 7, 22, 2, .protein),
        f("Lentils, cooked", "1/2 cup", 115, 9, 20, 0, .protein),
        f("Kidney beans, cooked", "1/2 cup", 112, 8, 20, 0, .protein),
        f("Edamame, shelled", "1/2 cup", 95, 9, 7, 4, .protein),
        f("Whey protein powder", "1 scoop (30 g)", 120, 24, 3, 1.5, .protein),
        f("Plant protein powder", "1 scoop", 120, 21, 5, 2, .protein),
        f("Protein shake, ready to drink", "1 bottle (11 oz)", 160, 30, 5, 3, .protein),
        f("Beef jerky", "1 oz", 90, 11, 5, 2, .protein),
    ]

    private static let dairy: [FoodItem] = [
        f("Egg, whole", "1 large", 72, 6, 0, 5, .dairy),
        f("Egg, hard-boiled", "1 large", 78, 6, 1, 5, .dairy),
        f("Egg whites", "1/2 cup", 63, 13, 1, 0, .dairy),
        f("Greek yogurt, nonfat plain", "3/4 cup (170 g)", 100, 17, 6, 0, .dairy),
        f("Greek yogurt, 2% plain", "3/4 cup (170 g)", 125, 17, 6, 3.5, .dairy),
        f("Greek yogurt, flavored", "1 cup (150 g)", 120, 12, 17, 0, .dairy),
        f("Yogurt, plain low-fat", "1 cup", 154, 13, 17, 4, .dairy),
        f("Cottage cheese, 2%", "1/2 cup", 90, 12, 5, 2.5, .dairy),
        f("Kefir, plain low-fat", "1 cup", 110, 10, 12, 2, .dairy),
        f("Milk, whole", "1 cup", 149, 8, 12, 8, .dairy),
        f("Milk, 2%", "1 cup", 122, 8, 12, 5, .dairy),
        f("Milk, skim", "1 cup", 83, 8, 12, 0, .dairy),
        f("Almond milk, unsweetened", "1 cup", 35, 1, 1, 3, .dairy),
        f("Oat milk", "1 cup", 120, 3, 16, 5, .dairy),
        f("Soy milk, unsweetened", "1 cup", 80, 7, 4, 4, .dairy),
        f("Half and half", "2 tbsp", 40, 1, 1, 3.5, .dairy),
        f("Cheddar cheese", "1 oz", 113, 7, 1, 9, .dairy),
        f("Swiss cheese", "1 slice (1 oz)", 108, 8, 1, 8, .dairy),
        f("Mozzarella, part-skim", "1 oz", 72, 7, 1, 4.5, .dairy),
        f("String cheese", "1 stick", 80, 7, 1, 6, .dairy),
        f("Feta cheese", "1 oz", 75, 4, 1, 6, .dairy),
        f("Parmesan, grated", "2 tbsp", 42, 4, 0, 3, .dairy),
        f("Cream cheese", "2 tbsp", 100, 2, 2, 10, .dairy),
    ]

    private static let grains: [FoodItem] = [
        f("Oatmeal, cooked", "1 cup", 166, 6, 28, 4, .grains),
        f("Oats, dry rolled", "1/2 cup (40 g)", 150, 5, 27, 3, .grains),
        f("White rice, cooked", "1 cup", 205, 4, 45, 0, .grains),
        f("Brown rice, cooked", "1 cup", 218, 5, 46, 2, .grains),
        f("Quinoa, cooked", "1 cup", 222, 8, 39, 4, .grains),
        f("Couscous, cooked", "1 cup", 176, 6, 36, 0, .grains),
        f("Pasta, cooked", "1 cup", 220, 8, 43, 1, .grains),
        f("Whole-wheat pasta, cooked", "1 cup", 180, 8, 38, 1, .grains),
        f("Bread, whole wheat", "1 slice", 80, 4, 14, 1, .grains),
        f("Bread, white", "1 slice", 75, 2, 14, 1, .grains),
        f("Sourdough bread", "1 slice", 120, 4, 23, 1, .grains),
        f("Bagel, plain", "1 medium", 270, 10, 53, 2, .grains),
        f("English muffin", "1 muffin", 130, 5, 25, 1, .grains),
        f("Hamburger bun", "1 bun", 140, 4, 26, 2, .grains),
        f("Pita, whole wheat", "1 pita", 170, 6, 35, 1.5, .grains),
        f("Naan", "1 piece", 260, 9, 45, 5, .grains),
        f("Tortilla, flour", "1 (8 inch)", 145, 4, 24, 3.5, .grains),
        f("Tortilla, corn", "1 (6 inch)", 55, 1, 11, 1, .grains),
        f("Potato, baked", "1 medium", 160, 4, 37, 0, .grains),
        f("Sweet potato, baked", "1 medium", 103, 2, 24, 0, .grains),
        f("Mashed potatoes", "1 cup", 235, 4, 35, 9, .grains),
        f("French fries", "1 medium serving", 365, 4, 48, 17, .grains),
        f("Corn on the cob", "1 medium ear", 90, 3, 19, 1.5, .grains),
        f("Granola", "1/2 cup", 260, 6, 36, 10, .grains),
        f("Cereal, whole grain", "1 cup", 145, 4, 30, 1, .grains),
        f("Pancakes", "2 medium", 172, 5, 22, 7, .grains),
        f("Waffle", "1 (7 inch)", 220, 6, 25, 11, .grains),
        f("Crackers, whole grain", "6 crackers", 125, 3, 20, 4, .grains),
        f("Rice cake", "1 cake", 35, 1, 7, 0, .grains),
    ]

    private static let fruit: [FoodItem] = [
        f("Banana", "1 medium", 105, 1, 27, 0, .fruit),
        f("Apple", "1 medium", 95, 0, 25, 0, .fruit),
        f("Orange", "1 medium", 62, 1, 15, 0, .fruit),
        f("Blueberries", "1 cup", 84, 1, 21, 0.5, .fruit),
        f("Strawberries", "1 cup", 50, 1, 12, 0, .fruit),
        f("Raspberries", "1 cup", 64, 1.5, 15, 1, .fruit),
        f("Grapes", "1 cup", 104, 1, 27, 0, .fruit),
        f("Pineapple", "1 cup chunks", 82, 1, 22, 0, .fruit),
        f("Mango", "1 cup", 99, 1, 25, 1, .fruit),
        f("Watermelon", "1 cup diced", 46, 1, 12, 0, .fruit),
        f("Pear", "1 medium", 101, 1, 27, 0, .fruit),
        f("Peach", "1 medium", 59, 1, 14, 0, .fruit),
        f("Grapefruit", "1/2 fruit", 52, 1, 13, 0, .fruit),
        f("Kiwi", "1 fruit", 42, 1, 10, 0, .fruit),
        f("Cherries", "1 cup", 97, 2, 25, 0, .fruit),
        f("Dates, Medjool", "2 dates", 133, 1, 36, 0, .fruit),
        f("Raisins", "1/4 cup", 120, 1, 32, 0, .fruit),
        f("Dried apricots", "1/4 cup", 78, 1, 20, 0, .fruit),
        f("Applesauce, unsweetened", "1/2 cup", 50, 0, 14, 0, .fruit),
    ]

    private static let vegetables: [FoodItem] = [
        f("Broccoli, cooked", "1 cup", 55, 4, 11, 0.5, .vegetables),
        f("Spinach, raw", "2 cups", 14, 2, 2, 0, .vegetables),
        f("Spinach, cooked", "1/2 cup", 21, 3, 3, 0, .vegetables),
        f("Salad greens", "2 cups", 15, 1, 3, 0, .vegetables),
        f("Garden salad, no dressing", "1 bowl", 35, 2, 7, 0, .vegetables),
        f("Kale, cooked", "1 cup", 36, 2.5, 7, 0.5, .vegetables),
        f("Carrots", "1 cup", 52, 1, 12, 0, .vegetables),
        f("Bell pepper", "1 medium", 30, 1, 7, 0, .vegetables),
        f("Tomato", "1 medium", 22, 1, 5, 0, .vegetables),
        f("Cucumber", "1 cup sliced", 16, 1, 4, 0, .vegetables),
        f("Celery", "2 stalks", 12, 0, 2, 0, .vegetables),
        f("Green beans, cooked", "1 cup", 44, 2, 10, 0, .vegetables),
        f("Asparagus", "6 spears", 20, 2, 4, 0, .vegetables),
        f("Cauliflower, cooked", "1 cup", 29, 2, 5, 0.5, .vegetables),
        f("Brussels sprouts, cooked", "1 cup", 56, 4, 11, 1, .vegetables),
        f("Zucchini, cooked", "1 cup", 27, 2, 5, 0.5, .vegetables),
        f("Mushrooms, cooked", "1/2 cup", 22, 2, 4, 0, .vegetables),
        f("Onion", "1/2 cup chopped", 32, 1, 7, 0, .vegetables),
        f("Peas, cooked", "1/2 cup", 62, 4, 11, 0, .vegetables),
        f("Beets, cooked", "1/2 cup", 37, 1, 8, 0, .vegetables),
        f("Butternut squash, cooked", "1 cup", 82, 2, 22, 0, .vegetables),
        f("Roasted vegetables with oil", "1 cup", 120, 3, 15, 6, .vegetables),
    ]

    private static let fats: [FoodItem] = [
        f("Olive oil", "1 tbsp", 119, 0, 0, 13.5, .fats),
        f("Coconut oil", "1 tbsp", 121, 0, 0, 13.5, .fats),
        f("Butter", "1 tbsp", 102, 0, 0, 11.5, .fats),
        f("Avocado", "1/2 medium", 160, 2, 9, 15, .fats),
        f("Guacamole", "1/4 cup", 90, 1, 5, 8, .fats),
        f("Almonds", "1 oz (23 nuts)", 164, 6, 6, 14, .fats),
        f("Walnuts", "1 oz", 185, 4, 4, 18, .fats),
        f("Cashews", "1 oz", 157, 5, 9, 12, .fats),
        f("Peanuts", "1 oz", 161, 7, 5, 14, .fats),
        f("Pistachios, shelled", "1 oz", 159, 6, 8, 13, .fats),
        f("Mixed nuts", "1 oz", 170, 5, 7, 15, .fats),
        f("Peanut butter", "2 tbsp", 190, 7, 7, 16, .fats),
        f("Almond butter", "2 tbsp", 196, 7, 6, 18, .fats),
        f("Chia seeds", "1 tbsp", 58, 2, 5, 4, .fats),
        f("Flaxseed, ground", "1 tbsp", 37, 1, 2, 3, .fats),
        f("Pumpkin seeds", "1 oz", 158, 9, 3, 14, .fats),
        f("Sunflower seeds", "1 oz", 165, 6, 6, 14, .fats),
        f("Hummus", "1/4 cup", 103, 5, 9, 6, .fats),
        f("Olives", "10 olives", 50, 0, 3, 5, .fats),
    ]

    private static let meals: [FoodItem] = [
        f("Chicken, rice & broccoli", "1 plate", 445, 43, 56, 5, .meals),
        f("Salmon, rice & vegetables", "1 plate", 545, 33, 56, 20, .meals),
        f("Grilled chicken salad", "1 bowl", 350, 35, 12, 18, .meals),
        f("Caesar salad with chicken", "1 bowl", 470, 35, 15, 30, .meals),
        f("Chicken stir-fry with rice", "1 plate", 505, 35, 60, 14, .meals),
        f("Burrito bowl, chicken", "1 bowl", 640, 42, 70, 21, .meals),
        f("Burrito, chicken", "1 burrito", 790, 40, 90, 30, .meals),
        f("Breakfast burrito", "1 burrito", 447, 20, 40, 23, .meals),
        f("Tacos, beef", "2 tacos", 350, 18, 26, 20, .meals),
        f("Fish tacos", "2 tacos", 392, 22, 40, 16, .meals),
        f("Chicken quesadilla", "1 quesadilla", 524, 28, 40, 28, .meals),
        f("Chicken wrap", "1 wrap", 442, 30, 40, 18, .meals),
        f("Turkey sandwich", "1 sandwich", 370, 28, 35, 13, .meals),
        f("Peanut butter & jelly sandwich", "1 sandwich", 390, 12, 50, 16, .meals),
        f("Cheeseburger", "1 burger", 520, 30, 40, 27, .meals),
        f("Fried chicken sandwich", "1 sandwich", 517, 28, 45, 25, .meals),
        f("Chicken tenders", "3 pieces", 380, 24, 24, 21, .meals),
        f("Pizza, cheese", "1 slice", 285, 12, 36, 10, .meals),
        f("Pizza, pepperoni", "1 slice", 310, 13, 35, 13, .meals),
        f("Spaghetti with meat sauce", "1 1/2 cups", 470, 24, 60, 15, .meals),
        f("Mac and cheese", "1 cup", 380, 14, 47, 15, .meals),
        f("Fried rice", "1 cup", 300, 8, 45, 10, .meals),
        f("Sushi, California roll", "8 pieces", 255, 9, 38, 7, .meals),
        f("Poke bowl", "1 bowl", 585, 35, 75, 16, .meals),
        f("Chili with beans", "1 cup", 290, 15, 30, 12, .meals),
        f("Chicken noodle soup", "1 1/2 cups", 145, 10, 15, 5, .meals),
        f("Lentil soup", "1 cup", 185, 12, 30, 2, .meals),
        f("Omelet, 3 eggs with cheese", "1 omelet", 380, 26, 2, 30, .meals),
        f("Scrambled eggs", "2 eggs", 182, 12, 2, 14, .meals),
        f("Avocado toast", "1 slice", 255, 6, 22, 16, .meals),
        f("Oatmeal with banana & peanut butter", "1 bowl", 365, 11, 58, 12, .meals),
        f("Protein smoothie (whey, banana, milk)", "16 oz", 355, 33, 42, 7, .meals),
    ]

    private static let snacks: [FoodItem] = [
        f("Protein bar", "1 bar", 210, 20, 22, 7, .snacks),
        f("Granola bar", "1 bar", 130, 2, 20, 5, .snacks),
        f("Apple with peanut butter", "1 apple + 2 tbsp", 285, 7, 32, 16, .snacks),
        f("Hummus & vegetables", "1/4 cup + vegetables", 140, 6, 16, 6, .snacks),
        f("Trail mix", "1/4 cup", 180, 5, 17, 11, .snacks),
        f("Popcorn, air-popped", "3 cups", 93, 3, 19, 1, .snacks),
        f("Potato chips", "1 oz", 152, 2, 15, 10, .snacks),
        f("Tortilla chips", "1 oz", 140, 2, 18, 7, .snacks),
        f("Pretzels", "1 oz", 108, 3, 23, 1, .snacks),
        f("Dark chocolate (70%+)", "1 oz", 170, 2, 13, 12, .snacks),
        f("Milk chocolate", "1 bar (1.55 oz)", 235, 3, 26, 13, .snacks),
        f("Cookie, chocolate chip", "1 medium", 150, 2, 20, 7, .snacks),
        f("Brownie", "1 piece", 235, 3, 36, 9, .snacks),
        f("Ice cream, vanilla", "1/2 cup", 140, 2, 16, 7, .snacks),
        f("Donut, glazed", "1 donut", 270, 4, 31, 15, .snacks),
        f("Muffin, blueberry", "1 bakery muffin", 420, 6, 60, 17, .snacks),
        f("Croissant", "1 medium", 231, 5, 26, 12, .snacks),
    ]

    private static let extras: [FoodItem] = [
        f("Honey", "1 tbsp", 64, 0, 17, 0, .extras),
        f("Maple syrup", "1 tbsp", 52, 0, 13, 0, .extras),
        f("Jam", "1 tbsp", 55, 0, 14, 0, .extras),
        f("Sugar", "1 tsp", 16, 0, 4, 0, .extras),
        f("Ketchup", "1 tbsp", 20, 0, 5, 0, .extras),
        f("BBQ sauce", "2 tbsp", 58, 0, 14, 0, .extras),
        f("Mayonnaise", "1 tbsp", 94, 0, 0, 10, .extras),
        f("Vinaigrette dressing", "2 tbsp", 100, 0, 3, 10, .extras),
        f("Ranch dressing", "2 tbsp", 130, 0, 2, 13, .extras),
        f("Marinara sauce", "1/2 cup", 70, 2, 10, 2.5, .extras),
        f("Salsa", "1/4 cup", 20, 1, 4, 0, .extras),
    ]

    private static let drinks: [FoodItem] = [
        f("Coffee, black", "1 cup", 2, 0, 0, 0, .drinks),
        f("Coffee with milk", "1 cup", 20, 1, 2, 1, .drinks),
        f("Latte, 2% milk", "12 oz", 150, 10, 15, 6, .drinks),
        f("Cappuccino", "12 oz", 100, 6, 10, 4, .drinks),
        f("Tea, unsweetened", "1 cup", 2, 0, 0, 0, .drinks),
        f("Orange juice", "1 cup", 112, 2, 26, 0, .drinks),
        f("Apple juice", "1 cup", 114, 0, 28, 0, .drinks),
        f("Fruit smoothie", "16 oz", 255, 4, 58, 1, .drinks),
        f("Chocolate milk, low-fat", "1 cup", 160, 8, 26, 2.5, .drinks),
        f("Coconut water", "1 cup", 45, 2, 9, 0, .drinks),
        f("Kombucha", "8 oz", 30, 0, 7, 0, .drinks),
        f("Cola", "1 can (12 oz)", 150, 0, 39, 0, .drinks),
        f("Diet soda", "1 can (12 oz)", 0, 0, 0, 0, .drinks),
        f("Beer, regular", "12 oz", 153, 2, 13, 0, .drinks),
        f("Beer, light", "12 oz", 103, 1, 6, 0, .drinks),
        f("Wine, red", "5 oz", 125, 0, 4, 0, .drinks),
        f("Wine, white", "5 oz", 121, 0, 4, 0, .drinks),
        f("Spirits", "1.5 oz", 97, 0, 0, 0, .drinks),
    ]

    private static let runFuel: [FoodItem] = [
        f("Energy gel", "1 packet", 100, 0, 23, 0, .runFuel),
        f("Energy chews", "1 serving", 100, 0, 24, 0, .runFuel),
        f("Energy waffle", "1 waffle", 140, 1, 21, 6, .runFuel),
        f("Sports drink", "20 oz", 140, 0, 36, 0, .runFuel),
        f("Electrolyte tablet in water", "1 tablet", 10, 0, 2, 0, .runFuel),
        f("Fig bars", "1 twin pack", 200, 3, 38, 5, .runFuel),
        f("Bagel with peanut butter", "1 bagel + 2 tbsp", 460, 17, 60, 18, .runFuel),
        f("Toast with honey", "2 slices + 1 tbsp", 224, 8, 45, 2, .runFuel),
    ]
}
