// The kinds of places. The words of OpenStreetMap and Overture are turned into the names that MapKit has for them.

public enum Category {
  private static let words: [String: String] = {
    let lists = [
      "Airport": "airport aerodrome international_airport domestic_airport airport_terminal", "AmusementPark": "theme_park amusement_park water_park", "Aquarium": "aquarium", "ATM": "atm atms",
      "Bakery": "bakery pastry patisserie_cake_shop desserts donuts cupcake_shop bagels", "Bank": "bank bank_credit_union banks credit_union", "Beach": "beach beach_resort",
      "Brewery": "brewery beer_garden brewpub", "Cafe": "cafe coffee coffee_shop tea_room tea ice_cream ice_cream_shop juice_bar bubble_tea smoothie_juice_bar", "Campground": "campground camp_site campsite caravan_site rv_park",
      "CarRental": "car_rental car_rental_agency", "EVCharger": "charging_station ev_charging_station", "FireStation": "fire_station fire_department", "FitnessCenter": "fitness_centre fitness_center gym yoga_studio pilates_studio sports_centre",
      "FoodMarket": "supermarket grocery grocery_store greengrocer butcher deli convenience convenience_store farmers_market butcher_shop organic_grocery_store marketplace food seafood",
      "GasStation": "fuel gas_station fuel_station", "Hospital": "hospital clinic emergency_room", "Hotel": "hotel lodging motel hostel guest_house resort bed_and_breakfast inn", "Laundry": "laundry laundromat dry_cleaning",
      "Library": "library", "Marina": "marina harbor boat_rental", "MovieTheater": "cinema movie_theater", "Museum": "museum art_museum history_museum science_museum childrens_museum art_gallery gallery modern_art_museum",
      "NationalPark": "national_park state_park", "Nightlife": "bar pub nightclub dance_club beer cocktail_bar wine_bar biergarten lounge sports_bar irish_pub dive_bar gay_bar music_venue",
      "Park": "park garden playground dog_park botanical_garden community_garden nature_reserve", "Parking": "parking parking_garage parking_lot", "Pharmacy": "pharmacy drugstore chemist", "Police": "police police_station police_department",
      "PostOffice": "post_office post post_box", "PublicTransport": "bus_station station railway subway train_station light_rail_and_subway_stations bus tram_stop metro_station ferry_terminal light_rail subway_entrance bus_stop halt transportation train_stop",
      "Restaurant": "restaurant fast_food fast_food_restaurant pizza_restaurant pizza burger_restaurant sandwich_shop food_court diner bistro steakhouse buffet_restaurant barbecue_restaurant sushi_restaurant",
      "Restroom": "toilets restroom public_toilet", "School": "school elementary_school high_school middle_school preschool kindergarten private_school public_school", "Stadium": "stadium stadium_arena arena baseball_stadium football_stadium basketball_stadium soccer_stadium",
      "Store": "store shop clothing_store clothing_shop department_store mall shopping_center shoe_store jewelry_store bookstore books book_store electronics hardware_store furniture_store toy_store gift_shop florist art_supply_store clothes shoes jewelry gift bicycle bicycle_shop boutique cosmetic_and_beauty_supplies womens_clothing_store mens_clothing_store optician thrift_store flowers_and_gifts_shop hardware furniture electronics_store sporting_goods music pet_store alcohol_shop liquor_store beer_wine_and_spirits",
      "Theater": "theatre theater performing_arts concert_hall arts_centre topic_concert_venue opera_house comedy_club theaters_and_performance_venues", "University": "university college college_university", "Winery": "winery", "Zoo": "zoo petting_zoo",
    ]
    var words: [String: String] = [:]
    for (name, list) in lists { for word in list.split(separator: " ") { words[String(word)] = name } }
    return words
  }()
  /// The part of MKPointOfInterestCategory's raw value after "MKPOICategory".
  public static func name(_ word: String) -> String? {
    words[word] ?? (word.hasSuffix("_restaurant") ? "Restaurant" : word.hasSuffix("_store") || word.hasSuffix("_shop") ? "Store" : word.hasSuffix("_museum") ? "Museum" : word.hasSuffix("_school") ? "School" : nil)
  }
  /// What a person typed: "coffee", "Gas stations". Nil for the name of a place.
  public static func search(_ text: String) -> Set<String>? {
    var word = text.lowercased().split { !$0.isLetter && !$0.isNumber }.joined(separator: "_")
    let common = ["food": ["Restaurant", "Cafe", "Bakery"], "coffee": ["Cafe"], "drinks": ["Nightlife", "Brewery"], "bars": ["Nightlife"], "groceries": ["FoodMarket"], "gas": ["GasStation"], "shopping": ["Store"], "shops": ["Store"],
                  "transit": ["PublicTransport"], "banks_atms": ["Bank", "ATM"], "banks": ["Bank"], "gyms": ["FitnessCenter"], "ev_charging": ["EVCharger"], "hotels": ["Hotel"], "movies": ["MovieTheater"], "theaters": ["Theater", "MovieTheater"], "dinner": ["Restaurant"],
                  "lunch": ["Restaurant", "Cafe"], "breakfast": ["Cafe", "Bakery", "Restaurant"], "post_offices": ["PostOffice"], "attractions": ["Museum", "Park", "Zoo", "Aquarium", "Theater", "AmusementPark"]]
    if let found = common[word] { return Set(found) }
    if let found = name(word) { return [found] }
    if word.hasSuffix("ies") { word = word.dropLast(3) + "y" } else if word.hasSuffix("es"), name(String(word.dropLast(2))) != nil { word.removeLast(2) } else if word.hasSuffix("s") { word.removeLast() }
    return common[word].map { Set($0) } ?? name(word).map { [$0] }
  }
}
