import { mkdirSync, readdirSync, unlinkSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { deflateSync } from "node:zlib";

type Kind = "product" | "dish" | "service";

type CatalogItem = {
  sku: string;
  name: string;
  brand?: string;
  section: string;
  quantityLabel?: string;
  suggestedMrpRupees: number;
  image: string;
  isVeg?: boolean;
};

type CatalogFile = {
  categorySlug: string;
  kind: Kind;
  filters: string[];
  items: CatalogItem[];
};

function item(
  sku: string,
  name: string,
  section: string,
  mrp: number,
  image: string,
  opts?: { brand?: string; qty?: string; veg?: boolean },
): CatalogItem {
  return {
    sku,
    name,
    section,
    suggestedMrpRupees: mrp,
    image,
    ...(opts?.brand ? { brand: opts.brand } : {}),
    ...(opts?.qty ? { quantityLabel: opts.qty } : {}),
    ...(opts?.veg !== undefined ? { isVeg: opts.veg } : {}),
  };
}

const grocery: CatalogFile = {
  categorySlug: "grocery-kirana",
  kind: "product",
  filters: [
    "Dairy",
    "Staples",
    "Pulses",
    "Oils",
    "Spices",
    "Snacks",
    "Beverages",
    "Personal care",
    "Household",
  ],
  items: [
    item("amul-taaza-500ml", "Amul Taaza Toned Milk", "Dairy", 30, "dairy-milk", { brand: "Amul", qty: "500 ml", veg: true }),
    item("amul-gold-500ml", "Amul Gold Full Cream Milk", "Dairy", 34, "dairy-milk", { brand: "Amul", qty: "500 ml", veg: true }),
    item("amul-curd-400g", "Amul Masti Dahi", "Dairy", 30, "dairy-curd", { brand: "Amul", qty: "400 g", veg: true }),
    item("amul-paneer-200g", "Amul Fresh Paneer", "Dairy", 90, "dairy-paneer", { brand: "Amul", qty: "200 g", veg: true }),
    item("amul-butter-100g", "Amul Butter", "Dairy", 58, "dairy-butter", { brand: "Amul", qty: "100 g", veg: true }),
    item("amul-cheese-200g", "Amul Cheese Slices", "Dairy", 135, "dairy-cheese", { brand: "Amul", qty: "200 g", veg: true }),
    item("amul-ghee-500ml", "Amul Ghee", "Dairy", 325, "dairy-ghee", { brand: "Amul", qty: "500 ml", veg: true }),
    item("mother-dairy-toned-500ml", "Mother Dairy Toned Milk", "Dairy", 29, "dairy-milk", { brand: "Mother Dairy", qty: "500 ml", veg: true }),
    item("amul-buttermilk-200ml", "Amul Chaas", "Dairy", 15, "dairy-curd", { brand: "Amul", qty: "200 ml", veg: true }),
    item("amul-lassi-200ml", "Amul Lassi", "Dairy", 20, "dairy-curd", { brand: "Amul", qty: "200 ml", veg: true }),
    item("nestle-everyday-400g", "Nestle Everyday Dairy Whitener", "Dairy", 215, "dairy-milk", { brand: "Nestle", qty: "400 g", veg: true }),
    item("aashirvaad-atta-5kg", "Aashirvaad Whole Wheat Atta", "Staples", 270, "atta", { brand: "Aashirvaad", qty: "5 kg", veg: true }),
    item("aashirvaad-atta-10kg", "Aashirvaad Atta", "Staples", 520, "atta", { brand: "Aashirvaad", qty: "10 kg", veg: true }),
    item("fortune-chakki-atta-5kg", "Fortune Chakki Fresh Atta", "Staples", 255, "atta", { brand: "Fortune", qty: "5 kg", veg: true }),
    item("india-gate-basmati-1kg", "India Gate Mini Mogra Basmati", "Staples", 95, "rice", { brand: "India Gate", qty: "1 kg", veg: true }),
    item("india-gate-regular-5kg", "India Gate Regular Basmati", "Staples", 480, "rice", { brand: "India Gate", qty: "5 kg", veg: true }),
    item("daawat-rozana-5kg", "Daawat Rozana Super", "Staples", 390, "rice", { brand: "Daawat", qty: "5 kg", veg: true }),
    item("sona-masoori-5kg", "Sona Masoori Rice", "Staples", 340, "rice", { qty: "5 kg", veg: true }),
    item("poha-1kg", "Thick Poha", "Staples", 70, "poha", { qty: "1 kg", veg: true }),
    item("suji-500g", "Suji / Rava", "Staples", 40, "suji", { qty: "500 g", veg: true }),
    item("maida-1kg", "Maida", "Staples", 55, "atta", { qty: "1 kg", veg: true }),
    item("besan-500g", "Besan", "Staples", 65, "dal", { qty: "500 g", veg: true }),
    item("daliya-500g", "Daliya (Broken Wheat)", "Staples", 45, "suji", { qty: "500 g", veg: true }),
    item("sugar-1kg", "White Sugar", "Staples", 48, "sugar", { qty: "1 kg", veg: true }),
    item("jaggery-500g", "Gur / Jaggery", "Staples", 55, "sugar", { qty: "500 g", veg: true }),
    item("toor-dal-1kg", "Toor Dal", "Pulses", 160, "dal", { qty: "1 kg", veg: true }),
    item("moong-dal-1kg", "Moong Dal", "Pulses", 150, "dal", { qty: "1 kg", veg: true }),
    item("chana-dal-1kg", "Chana Dal", "Pulses", 120, "dal", { qty: "1 kg", veg: true }),
    item("masoor-dal-1kg", "Masoor Dal", "Pulses", 130, "dal", { qty: "1 kg", veg: true }),
    item("urad-dal-1kg", "Urad Dal", "Pulses", 165, "dal", { qty: "1 kg", veg: true }),
    item("rajma-500g", "Rajma", "Pulses", 95, "dal", { qty: "500 g", veg: true }),
    item("kabuli-chana-500g", "Kabuli Chana", "Pulses", 90, "dal", { qty: "500 g", veg: true }),
    item("kala-chana-500g", "Kala Chana", "Pulses", 70, "dal", { qty: "500 g", veg: true }),
    item("moong-whole-500g", "Whole Moong", "Pulses", 85, "dal", { qty: "500 g", veg: true }),
    item("fortune-sunflower-1l", "Fortune Sunflower Oil", "Oils", 145, "oil", { brand: "Fortune", qty: "1 L", veg: true }),
    item("fortune-mustard-1l", "Fortune Kachi Ghani Mustard Oil", "Oils", 175, "oil", { brand: "Fortune", qty: "1 L", veg: true }),
    item("saffola-gold-1l", "Saffola Gold Oil", "Oils", 185, "oil", { brand: "Saffola", qty: "1 L", veg: true }),
    item("groundnut-oil-1l", "Groundnut Oil", "Oils", 190, "oil", { qty: "1 L", veg: true }),
    item("soyabean-oil-1l", "Soyabean Oil", "Oils", 130, "oil", { qty: "1 L", veg: true }),
    item("tata-salt-1kg", "Tata Salt", "Spices", 28, "salt", { brand: "Tata", qty: "1 kg", veg: true }),
    item("tata-salt-lite-1kg", "Tata Salt Lite", "Spices", 40, "salt", { brand: "Tata", qty: "1 kg", veg: true }),
    item("haldi-200g", "Turmeric Powder", "Spices", 55, "spice", { qty: "200 g", veg: true }),
    item("lal-mirch-200g", "Red Chilli Powder", "Spices", 70, "spice", { qty: "200 g", veg: true }),
    item("dhania-200g", "Coriander Powder", "Spices", 60, "spice", { qty: "200 g", veg: true }),
    item("jeera-100g", "Jeera (Cumin)", "Spices", 55, "spice", { qty: "100 g", veg: true }),
    item("garam-masala-100g", "Garam Masala", "Spices", 65, "spice", { qty: "100 g", veg: true }),
    item("everest-tikka-50g", "Everest Tikka Masala", "Spices", 45, "spice", { brand: "Everest", qty: "50 g", veg: true }),
    item("mdh-kitchen-king-100g", "MDH Kitchen King", "Spices", 72, "spice", { brand: "MDH", qty: "100 g", veg: true }),
    item("hing-50g", "Hing (Asafoetida)", "Spices", 80, "spice", { qty: "50 g", veg: true }),
    item("mustard-seeds-100g", "Rai / Mustard Seeds", "Spices", 30, "spice", { qty: "100 g", veg: true }),
    item("parle-g-70g", "Parle-G Glucose Biscuits", "Snacks", 10, "biscuit", { brand: "Parle", qty: "70 g", veg: true }),
    item("parle-g-250g", "Parle-G Family Pack", "Snacks", 35, "biscuit", { brand: "Parle", qty: "250 g", veg: true }),
    item("marie-gold-250g", "Britannia Marie Gold", "Snacks", 40, "biscuit", { brand: "Britannia", qty: "250 g", veg: true }),
    item("good-day-200g", "Britannia Good Day Cashew", "Snacks", 45, "biscuit", { brand: "Britannia", qty: "200 g", veg: true }),
    item("hide-seek-120g", "Parle Hide & Seek", "Snacks", 40, "biscuit", { brand: "Parle", qty: "120 g", veg: true }),
    item("maggi-70g", "Maggi 2-Minute Noodles", "Snacks", 14, "noodle", { brand: "Maggi", qty: "70 g", veg: true }),
    item("maggi-pack-560g", "Maggi Noodles 8-Pack", "Snacks", 108, "noodle", { brand: "Maggi", qty: "560 g", veg: true }),
    item("top-ramen-70g", "Top Ramen Curry", "Snacks", 14, "noodle", { brand: "Nissin", qty: "70 g", veg: true }),
    item("lays-classic-52g", "Lay's Classic Salted", "Snacks", 20, "chips", { brand: "Lay's", qty: "52 g", veg: true }),
    item("kurkure-masala-90g", "Kurkure Masala Munch", "Snacks", 20, "chips", { brand: "Kurkure", qty: "90 g", veg: true }),
    item("haldiram-bhujia-200g", "Haldiram's Aloo Bhujia", "Snacks", 55, "namkeen", { brand: "Haldiram's", qty: "200 g", veg: true }),
    item("haldiram-mixture-200g", "Haldiram's Navratan Mixture", "Snacks", 55, "namkeen", { brand: "Haldiram's", qty: "200 g", veg: true }),
    item("uncle-chips-60g", "Uncle Chipps Spicy Treat", "Snacks", 20, "chips", { brand: "Uncle Chipps", qty: "60 g", veg: true }),
    item("tata-tea-250g", "Tata Tea Gold", "Beverages", 145, "tea", { brand: "Tata Tea", qty: "250 g", veg: true }),
    item("red-label-250g", "Brooke Bond Red Label", "Beverages", 130, "tea", { brand: "Brooke Bond", qty: "250 g", veg: true }),
    item("taj-mahal-250g", "Taj Mahal Tea", "Beverages", 175, "tea", { brand: "Taj Mahal", qty: "250 g", veg: true }),
    item("bru-instant-50g", "Bru Instant Coffee", "Beverages", 95, "coffee", { brand: "Bru", qty: "50 g", veg: true }),
    item("nescafe-classic-50g", "Nescafe Classic", "Beverages", 145, "coffee", { brand: "Nescafe", qty: "50 g", veg: true }),
    item("bournvita-500g", "Cadbury Bournvita", "Beverages", 245, "health-drink", { brand: "Cadbury", qty: "500 g", veg: true }),
    item("horlicks-500g", "Horlicks Classic Malt", "Beverages", 255, "health-drink", { brand: "Horlicks", qty: "500 g", veg: true }),
    item("thums-up-750ml", "Thums Up", "Beverages", 40, "drink", { brand: "Thums Up", qty: "750 ml", veg: true }),
    item("coca-cola-750ml", "Coca-Cola", "Beverages", 40, "drink", { brand: "Coca-Cola", qty: "750 ml", veg: true }),
    item("sprite-750ml", "Sprite", "Beverages", 40, "drink", { brand: "Sprite", qty: "750 ml", veg: true }),
    item("frooti-160ml", "Frooti Mango Drink", "Beverages", 20, "drink", { brand: "Frooti", qty: "160 ml", veg: true }),
    item("real-mixed-1l", "Real Mixed Fruit Juice", "Beverages", 110, "drink", { brand: "Real", qty: "1 L", veg: true }),
    item("bisleri-1l", "Bisleri Packaged Water", "Beverages", 20, "water", { brand: "Bisleri", qty: "1 L", veg: true }),
    item("lifebuoy-125g", "Lifebuoy Soap", "Personal care", 32, "soap", { brand: "Lifebuoy", qty: "125 g" }),
    item("dove-100g", "Dove Beauty Bar", "Personal care", 55, "soap", { brand: "Dove", qty: "100 g" }),
    item("dettol-soap-75g", "Dettol Soap", "Personal care", 40, "soap", { brand: "Dettol", qty: "75 g" }),
    item("clinic-plus-80ml", "Clinic Plus Shampoo", "Personal care", 58, "shampoo", { brand: "Clinic Plus", qty: "80 ml" }),
    item("head-shoulders-80ml", "Head & Shoulders", "Personal care", 99, "shampoo", { brand: "Head & Shoulders", qty: "80 ml" }),
    item("colgate-100g", "Colgate Strong Teeth", "Personal care", 62, "toothpaste", { brand: "Colgate", qty: "100 g" }),
    item("sensodyne-80g", "Sensodyne Repair & Protect", "Personal care", 145, "toothpaste", { brand: "Sensodyne", qty: "80 g" }),
    item("closeup-150g", "Closeup Red Hot", "Personal care", 85, "toothpaste", { brand: "Closeup", qty: "150 g" }),
    item("gillette-foam-196g", "Gillette Foam Regular", "Personal care", 99, "personal", { brand: "Gillette", qty: "196 g" }),
    item("surf-excel-1kg", "Surf Excel Easy Wash", "Household", 135, "detergent", { brand: "Surf Excel", qty: "1 kg" }),
    item("rin-1kg", "Rin Detergent Powder", "Household", 85, "detergent", { brand: "Rin", qty: "1 kg" }),
    item("tide-1kg", "Tide Plus", "Household", 125, "detergent", { brand: "Tide", qty: "1 kg" }),
    item("vim-bar-200g", "Vim Dishwash Bar", "Household", 22, "dishwash", { brand: "Vim", qty: "200 g" }),
    item("vim-liquid-250ml", "Vim Dishwash Liquid", "Household", 55, "dishwash", { brand: "Vim", qty: "250 ml" }),
    item("harpic-500ml", "Harpic Power Plus", "Household", 99, "cleaner", { brand: "Harpic", qty: "500 ml" }),
    item("lizol-500ml", "Lizol Disinfectant", "Household", 105, "cleaner", { brand: "Lizol", qty: "500 ml" }),
    item("phenyl-1l", "White Phenyl", "Household", 70, "cleaner", { qty: "1 L" }),
    item("agarbatti-pack", "Cycle Agarbatti", "Household", 45, "agarbatti", { brand: "Cycle" }),
    item("matches-pack", "Safety Matches Pack", "Household", 10, "matches"),
    item("garbage-bags-30", "Garbage Bags (30)", "Household", 60, "bags", { qty: "30 pcs" }),
    item("tissue-roll", "Toilet Tissue Roll", "Household", 35, "tissue"),
  ],
};

const fruits: CatalogFile = {
  categorySlug: "fruits-vegetables",
  kind: "product",
  filters: ["Vegetables", "Fruits", "Leafy", "Herbs"],
  items: [
    item("tomato-1kg", "Tomato", "Vegetables", 40, "tomato", { qty: "1 kg", veg: true }),
    item("onion-1kg", "Onion", "Vegetables", 35, "onion", { qty: "1 kg", veg: true }),
    item("potato-1kg", "Potato", "Vegetables", 30, "potato", { qty: "1 kg", veg: true }),
    item("green-chilli-250g", "Green Chilli", "Vegetables", 25, "chilli", { qty: "250 g", veg: true }),
    item("capsicum-500g", "Capsicum", "Vegetables", 45, "capsicum", { qty: "500 g", veg: true }),
    item("carrot-500g", "Carrot", "Vegetables", 35, "carrot", { qty: "500 g", veg: true }),
    item("cucumber-500g", "Cucumber", "Vegetables", 30, "cucumber", { qty: "500 g", veg: true }),
    item("cauliflower-1pc", "Cauliflower", "Vegetables", 40, "cauliflower", { qty: "1 pc", veg: true }),
    item("cabbage-1pc", "Cabbage", "Vegetables", 35, "cabbage", { qty: "1 pc", veg: true }),
    item("brinjal-500g", "Brinjal", "Vegetables", 30, "brinjal", { qty: "500 g", veg: true }),
    item("bhindi-500g", "Bhindi (Okra)", "Vegetables", 40, "bhindi", { qty: "500 g", veg: true }),
    item("lauki-1pc", "Lauki (Bottle Gourd)", "Vegetables", 35, "lauki", { qty: "1 pc", veg: true }),
    item("ginger-250g", "Ginger", "Vegetables", 40, "ginger", { qty: "250 g", veg: true }),
    item("garlic-250g", "Garlic", "Vegetables", 50, "garlic", { qty: "250 g", veg: true }),
    item("lemon-6pc", "Lemon", "Vegetables", 30, "lemon", { qty: "6 pcs", veg: true }),
    item("banana-dozen", "Banana", "Fruits", 50, "banana", { qty: "1 dozen", veg: true }),
    item("apple-1kg", "Apple", "Fruits", 180, "apple", { qty: "1 kg", veg: true }),
    item("orange-1kg", "Orange", "Fruits", 80, "orange", { qty: "1 kg", veg: true }),
    item("mango-1kg", "Mango", "Fruits", 120, "mango", { qty: "1 kg", veg: true }),
    item("papaya-1pc", "Papaya", "Fruits", 60, "papaya", { qty: "1 pc", veg: true }),
    item("pomegranate-1kg", "Pomegranate", "Fruits", 160, "pomegranate", { qty: "1 kg", veg: true }),
    item("grapes-500g", "Grapes", "Fruits", 90, "grapes", { qty: "500 g", veg: true }),
    item("watermelon-1pc", "Watermelon", "Fruits", 80, "watermelon", { qty: "1 pc", veg: true }),
    item("guava-500g", "Guava", "Fruits", 50, "guava", { qty: "500 g", veg: true }),
    item("mosambi-1kg", "Mosambi", "Fruits", 70, "orange", { qty: "1 kg", veg: true }),
    item("spinach-1bunch", "Palak (Spinach)", "Leafy", 20, "leafy", { qty: "1 bunch", veg: true }),
    item("methi-1bunch", "Methi", "Leafy", 20, "leafy", { qty: "1 bunch", veg: true }),
    item("coriander-1bunch", "Dhaniya (Coriander)", "Leafy", 15, "leafy", { qty: "1 bunch", veg: true }),
    item("mint-1bunch", "Pudina (Mint)", "Leafy", 15, "leafy", { qty: "1 bunch", veg: true }),
    item("curry-leaves", "Curry Leaves", "Herbs", 10, "leafy", { qty: "1 bunch", veg: true }),
    item("coconut-1pc", "Coconut", "Herbs", 35, "coconut", { qty: "1 pc", veg: true }),
    item("peas-500g", "Green Peas", "Vegetables", 50, "peas", { qty: "500 g", veg: true }),
    item("beans-500g", "French Beans", "Vegetables", 45, "beans", { qty: "500 g", veg: true }),
    item("beetroot-500g", "Beetroot", "Vegetables", 40, "beetroot", { qty: "500 g", veg: true }),
    item("radish-1bunch", "Mooli (Radish)", "Vegetables", 25, "radish", { qty: "1 bunch", veg: true }),
    item("sweet-lime-1kg", "Sweet Lime", "Fruits", 70, "orange", { qty: "1 kg", veg: true }),
    item("chikoo-500g", "Chikoo", "Fruits", 60, "chikoo", { qty: "500 g", veg: true }),
    item("pear-1kg", "Pear", "Fruits", 140, "pear", { qty: "1 kg", veg: true }),
    item("bathua-1bunch", "Bathua", "Leafy", 20, "leafy", { qty: "1 bunch", veg: true }),
    item("amaranth-1bunch", "Chaulai", "Leafy", 18, "leafy", { qty: "1 bunch", veg: true }),
    item("tulsi-1bunch", "Tulsi", "Herbs", 15, "leafy", { qty: "1 bunch", veg: true }),
  ],
};

const pharmacy: CatalogFile = {
  categorySlug: "pharmacy-chemist",
  kind: "product",
  filters: ["Pain/fever OTC", "First aid", "Personal care", "Baby"],
  items: [
    item("dolo-650-15", "Dolo 650", "Pain/fever OTC", 30, "tablet", { brand: "Dolo", qty: "15 tabs" }),
    item("crocin-650-15", "Crocin Advance 650", "Pain/fever OTC", 32, "tablet", { brand: "Crocin", qty: "15 tabs" }),
    item("calpol-500-15", "Calpol 500", "Pain/fever OTC", 28, "tablet", { brand: "Calpol", qty: "15 tabs" }),
    item("combiflam-20", "Combiflam", "Pain/fever OTC", 45, "tablet", { brand: "Combiflam", qty: "20 tabs" }),
    item("disprin-10", "Disprin", "Pain/fever OTC", 15, "tablet", { brand: "Disprin", qty: "10 tabs" }),
    item("vicks-action-500", "Vicks Action 500", "Pain/fever OTC", 40, "tablet", { brand: "Vicks", qty: "10 tabs" }),
    item("vicks-vaporub-25g", "Vicks VapoRub", "Pain/fever OTC", 55, "balm", { brand: "Vicks", qty: "25 g" }),
    item("zandu-balm-8ml", "Zandu Balm", "Pain/fever OTC", 45, "balm", { brand: "Zandu", qty: "8 ml" }),
    item("volini-spray-40g", "Volini Spray", "Pain/fever OTC", 165, "spray", { brand: "Volini", qty: "40 g" }),
    item("ors-sachet", "ORS Electral Sachet", "First aid", 22, "sachet", { brand: "Electral" }),
    item("band-aid-pack", "Band-Aid Regular", "First aid", 35, "bandage", { brand: "Band-Aid" }),
    item("cotton-roll-50g", "Surgical Cotton", "First aid", 40, "cotton", { qty: "50 g" }),
    item("betadine-50ml", "Betadine Solution", "First aid", 85, "antiseptic", { brand: "Betadine", qty: "50 ml" }),
    item("dettol-550ml", "Dettol Antiseptic", "First aid", 110, "antiseptic", { brand: "Dettol", qty: "550 ml" }),
    item("savlon-200ml", "Savlon Antiseptic", "First aid", 85, "antiseptic", { brand: "Savlon", qty: "200 ml" }),
    item("thermometer-digital", "Digital Thermometer", "First aid", 149, "thermometer"),
    item("nivea-soft-100ml", "Nivea Soft Cream", "Personal care", 99, "cream", { brand: "Nivea", qty: "100 ml" }),
    item("himalaya-face-wash", "Himalaya Neem Face Wash", "Personal care", 135, "facewash", { brand: "Himalaya", qty: "100 ml" }),
    item("hand-sanitizer-100ml", "Hand Sanitizer", "Personal care", 50, "sanitizer", { qty: "100 ml" }),
    item("whisper-regular", "Whisper Ultra", "Personal care", 85, "personal", { brand: "Whisper" }),
    item("stayfree-secure", "Stayfree Secure", "Personal care", 78, "personal", { brand: "Stayfree" }),
    item("pampers-pants-m", "Pampers Pants M", "Baby", 399, "diaper", { brand: "Pampers", qty: "24 pcs" }),
    item("huggies-pants-m", "Huggies Wonder Pants M", "Baby", 379, "diaper", { brand: "Huggies", qty: "24 pcs" }),
    item("johnson-baby-oil", "Johnson's Baby Oil", "Baby", 145, "baby", { brand: "Johnson's", qty: "100 ml" }),
    item("cerelac-wheat-300g", "Nestle Cerelac Wheat", "Baby", 265, "baby-food", { brand: "Cerelac", qty: "300 g" }),
    item("lactogen-1-400g", "Lactogen 1", "Baby", 455, "baby-food", { brand: "Lactogen", qty: "400 g" }),
  ],
};

function many(
  slug: string,
  kind: Kind,
  filters: string[],
  rows: CatalogItem[],
): CatalogFile {
  return { categorySlug: slug, kind, filters, items: rows };
}

const electronics = many("electronics-mobiles", "product", ["Cables", "Audio", "Power", "Mobile accessories"], [
  item("usb-c-cable", "USB-C Charging Cable", "Cables", 199, "cable", { qty: "1 m" }),
  item("micro-usb-cable", "Micro USB Cable", "Cables", 149, "cable", { qty: "1 m" }),
  item("lightning-cable", "Lightning Cable", "Cables", 349, "cable", { qty: "1 m" }),
  item("hdmi-cable-1.5m", "HDMI Cable", "Cables", 299, "cable", { qty: "1.5 m" }),
  item("aux-cable", "3.5mm AUX Cable", "Cables", 99, "cable", { qty: "1 m" }),
  item("earbuds-wired", "Wired Earphones", "Audio", 249, "earbuds"),
  item("wireless-earbuds", "Wireless Earbuds", "Audio", 999, "earbuds"),
  item("bluetooth-neckband", "Bluetooth Neckband", "Audio", 799, "earbuds"),
  item("bluetooth-speaker", "Portable Bluetooth Speaker", "Audio", 1299, "speaker"),
  item("power-bank-10000", "Power Bank 10000mAh", "Power", 1299, "powerbank", { qty: "10000 mAh" }),
  item("power-bank-20000", "Power Bank 20000mAh", "Power", 1899, "powerbank", { qty: "20000 mAh" }),
  item("wall-charger-20w", "20W Fast Wall Charger", "Power", 499, "charger"),
  item("car-charger", "Dual USB Car Charger", "Power", 299, "charger"),
  item("phone-case-generic", "Universal Phone Back Cover", "Mobile accessories", 199, "phonecase"),
  item("tempered-glass", "Tempered Glass Screen Guard", "Mobile accessories", 149, "screenguard"),
  item("selfie-stick", "Selfie Stick", "Mobile accessories", 349, "gadget"),
  item("otg-adapter", "USB-C OTG Adapter", "Mobile accessories", 129, "cable"),
  item("memory-card-64gb", "microSD Card 64GB", "Mobile accessories", 499, "memory", { qty: "64 GB" }),
  item("phone-stand", "Desktop Phone Stand", "Mobile accessories", 199, "gadget"),
  item("usb-hub", "4-Port USB Hub", "Mobile accessories", 399, "gadget"),
  item("type-c-hub", "USB-C Multiport Hub", "Cables", 699, "gadget"),
  item("lan-cable", "Ethernet LAN Cable", "Cables", 149, "cable", { qty: "2 m" }),
  item("wired-mic", "Clip-on Mic", "Audio", 399, "earbuds"),
  item("surge-protector", "Surge Protector Strip", "Power", 449, "extension"),
  item("ring-light", "Phone Ring Light", "Mobile accessories", 499, "gadget"),
]);

const fashion = many("fashion-clothing", "product", ["Men", "Women", "Kids", "Innerwear"], [
  item("cotton-tee-men", "Men's Cotton T-Shirt", "Men", 399, "shirt"),
  item("formal-shirt-men", "Men's Formal Shirt", "Men", 799, "shirt"),
  item("jeans-men", "Men's Slim Fit Jeans", "Men", 999, "jeans"),
  item("kurta-men", "Men's Cotton Kurta", "Men", 699, "kurta"),
  item("track-pant-men", "Men's Track Pant", "Men", 599, "pant"),
  item("kurti-women", "Printed Kurti", "Women", 699, "kurti"),
  item("salwar-suit", "Salwar Suit Set", "Women", 1299, "kurti"),
  item("saree-cotton", "Cotton Saree", "Women", 899, "saree"),
  item("leggings-women", "Women's Leggings", "Women", 349, "pant"),
  item("dupatta", "Printed Dupatta", "Women", 249, "dupatta"),
  item("kids-tee", "Kids T-Shirt", "Kids", 299, "shirt"),
  item("kids-shorts", "Kids Shorts", "Kids", 249, "pant"),
  item("school-uniform-shirt", "School Uniform Shirt", "Kids", 399, "shirt"),
  item("vest-pack", "Men's Vest Pack of 3", "Innerwear", 249, "innerwear"),
  item("briefs-pack", "Men's Briefs Pack of 3", "Innerwear", 299, "innerwear"),
  item("women-bra", "Cotton Bra", "Innerwear", 349, "innerwear"),
  item("hoodie-men", "Men's Hoodie", "Men", 899, "shirt"),
  item("palazzo-women", "Women's Palazzo", "Women", 499, "pant"),
  item("kids-frock", "Kids Frock", "Kids", 449, "kurti"),
  item("women-panty-pack", "Women's Panty Pack of 3", "Innerwear", 249, "innerwear"),
]);

const footwear = many("footwear", "product", ["Casual", "Sports", "Formal", "Kids"], [
  item("sports-shoes", "Sports Shoes", "Sports", 1499, "shoes"),
  item("running-shoes", "Running Shoes", "Sports", 1799, "shoes"),
  item("sandals", "Everyday Sandals", "Casual", 499, "sandals"),
  item("slippers", "Rubber Slippers", "Casual", 199, "slippers"),
  item("crocs-style", "Clog Sandals", "Casual", 799, "sandals"),
  item("formal-leather", "Formal Leather Shoes", "Formal", 1899, "formal-shoes"),
  item("loafers", "Loafers", "Formal", 1299, "formal-shoes"),
  item("kolhapuri", "Kolhapuri Chappal", "Casual", 699, "sandals"),
  item("kids-school-shoes", "Kids School Shoes", "Kids", 699, "shoes"),
  item("kids-sandals", "Kids Sandals", "Kids", 399, "sandals"),
  item("women-heels", "Women's Heels", "Formal", 999, "heels"),
  item("women-flats", "Women's Flats", "Casual", 499, "sandals"),
  item("canvas-sneakers", "Canvas Sneakers", "Casual", 899, "shoes"),
  item("floaters", "Men's Floaters", "Casual", 699, "sandals"),
  item("sports-socks", "Sports Socks Pack of 3", "Sports", 199, "socks"),
  item("ankle-boots", "Ankle Boots", "Formal", 1599, "formal-shoes"),
  item("kids-sports", "Kids Sports Shoes", "Kids", 799, "shoes"),
  item("women-wedges", "Women's Wedges", "Formal", 899, "heels"),
  item("house-slippers", "House Slippers", "Casual", 249, "slippers"),
  item("school-socks", "Kids School Socks", "Kids", 99, "socks"),
]);

const hardware: CatalogFile = {
  categorySlug: "hardware-paints",
  kind: "product",
  filters: ["Hand tools", "Fasteners", "Electrical", "Plumbing", "Paints", "Adhesives"],
  items: [
    item("claw-hammer", "Claw Hammer", "Hand tools", 250, "hammer"),
    item("screwdriver-set", "Screwdriver Set", "Hand tools", 199, "screwdriver", { qty: "6 pcs" }),
    item("pliers", "Combination Pliers", "Hand tools", 180, "pliers"),
    item("tape-measure-5m", "Measuring Tape 5m", "Hand tools", 90, "tape", { qty: "5 m" }),
    item("spanner-set", "Spanner Set", "Hand tools", 349, "spanner", { qty: "8 pcs" }),
    item("hacksaw", "Hacksaw Frame + Blade", "Hand tools", 160, "saw"),
    item("utility-knife", "Utility Knife", "Hand tools", 80, "knife"),
    item("allen-key-set", "Allen Key Set", "Hand tools", 120, "allen"),
    item("nails-1inch", "Iron Nails 1 inch", "Fasteners", 40, "nails", { qty: "100 g" }),
    item("screws-pack", "Wood Screws Assortment", "Fasteners", 120, "screws"),
    item("wall-plugs", "Wall Plugs (Gitti)", "Fasteners", 50, "screws", { qty: "50 pcs" }),
    item("nut-bolt-pack", "Nut Bolt Pack", "Fasteners", 90, "screws"),
    item("hinges-4inch", "Door Hinges 4 inch", "Fasteners", 80, "hinge", { qty: "1 pair" }),
    item("tower-bolt", "Tower Bolt", "Fasteners", 60, "lock"),
    item("padlock", "Padlock", "Fasteners", 149, "lock"),
    item("door-lock", "Mortise Door Lock", "Fasteners", 399, "lock"),
    item("house-wire-1mm", "House Wire 1.0 sq mm", "Electrical", 45, "wire", { qty: "10 m" }),
    item("switch-6a", "6A Switch", "Electrical", 35, "switch"),
    item("socket-6a", "6A Socket", "Electrical", 55, "socket"),
    item("mcb-16a", "16A MCB", "Electrical", 180, "mcb"),
    item("led-bulb-9w", "LED Bulb 9W", "Electrical", 70, "bulb"),
    item("led-bulb-12w", "LED Bulb 12W", "Electrical", 90, "bulb"),
    item("tube-light-20w", "LED Tube Light 20W", "Electrical", 180, "tube"),
    item("extension-board", "4-Socket Extension Board", "Electrical", 249, "extension"),
    item("holder", "Bulb Holder", "Electrical", 25, "holder"),
    item("pvc-pipe-20mm", "PVC Pipe 20mm", "Plumbing", 60, "pipe", { qty: "3 m" }),
    item("pvc-elbow", "PVC Elbow 20mm", "Plumbing", 15, "pipe-fitting"),
    item("ptfe-tape", "Teflon Tape", "Plumbing", 20, "tape"),
    item("tap-pillar", "Pillar Cock Tap", "Plumbing", 220, "tap"),
    item("angle-cock", "Angle Cock", "Plumbing", 180, "tap"),
    item("health-faucet", "Health Faucet", "Plumbing", 349, "tap"),
    item("emulsion-1l", "Interior Emulsion Paint 1L", "Paints", 450, "paint", { qty: "1 L" }),
    item("distemper-1kg", "Distemper 1kg", "Paints", 180, "paint", { qty: "1 kg" }),
    item("primer-1l", "Wall Primer 1L", "Paints", 220, "paint", { qty: "1 L" }),
    item("enamel-500ml", "Enamel Paint 500ml", "Paints", 160, "paint", { qty: "500 ml" }),
    item("paint-brush-2inch", "Paint Brush 2 inch", "Paints", 40, "brush"),
    item("paint-roller", "Paint Roller Set", "Paints", 120, "roller"),
    item("wall-putty-1kg", "Wall Putty 1kg", "Paints", 55, "putty", { qty: "1 kg" }),
    item("sandpaper-pack", "Sandpaper Pack", "Paints", 40, "sandpaper"),
    item("fevicol-500g", "Fevicol SH", "Adhesives", 95, "glue", { brand: "Fevicol", qty: "500 g" }),
    item("fevikwik", "Fevikwik", "Adhesives", 10, "glue", { brand: "Fevikwik" }),
    item("m-seal", "M-Seal", "Adhesives", 40, "putty", { brand: "M-Seal" }),
    item("wd40-small", "WD-40", "Adhesives", 149, "spray", { brand: "WD-40" }),
    item("electrical-tape", "Insulation Tape", "Adhesives", 20, "tape"),
    item("spirit-level", "Spirit Level", "Hand tools", 160, "level"),
    item("try-square", "Try Square", "Hand tools", 90, "square"),
    item("chisel-set", "Wood Chisel Set", "Hand tools", 220, "chisel"),
    item("wire-cutter", "Wire Cutter", "Hand tools", 140, "pliers"),
    item("rawl-plugs", "Rawl Plug Pack", "Fasteners", 60, "screws", { qty: "50 pcs" }),
    item("hasp-staple", "Hasp & Staple", "Fasteners", 70, "lock"),
    item("switch-16a", "16A Switch", "Electrical", 55, "switch"),
    item("socket-16a", "16A Socket", "Electrical", 75, "socket"),
    item("led-downlight", "LED Downlight 7W", "Electrical", 120, "bulb"),
    item("ball-valve", "Ball Valve 1/2 inch", "Plumbing", 160, "tap"),
    item("sink-waste", "Sink Waste Coupling", "Plumbing", 90, "pipe-fitting"),
    item("exterior-emulsion-1l", "Exterior Emulsion 1L", "Paints", 520, "paint", { qty: "1 L" }),
    item("fevicol-sh-1kg", "Fevicol SH 1kg", "Adhesives", 180, "glue", { brand: "Fevicol", qty: "1 kg" }),
  ],
};

const homeDecor = many("home-decor", "product", ["Lighting", "Decor", "Kitchen", "Storage"], [
  item("table-lamp", "Table Lamp", "Lighting", 799, "lamp"),
  item("led-strip", "LED Strip Light 5m", "Lighting", 349, "led-strip"),
  item("night-lamp", "Night Lamp", "Lighting", 199, "lamp"),
  item("ceiling-light", "Ceiling Light", "Lighting", 899, "lamp"),
  item("wall-frame", "Wall Photo Frame", "Decor", 349, "frame"),
  item("cushion-cover-set", "Cushion Cover Set of 4", "Decor", 499, "cushion"),
  item("door-mat", "Door Mat", "Decor", 249, "mat"),
  item("curtain-set", "Window Curtain Pair", "Decor", 699, "curtain"),
  item("artificial-plant", "Artificial Plant", "Decor", 299, "plant"),
  item("wall-clock", "Wall Clock", "Decor", 449, "clock"),
  item("steel-bottle", "Steel Water Bottle", "Kitchen", 249, "bottle"),
  item("lunch-box", "Steel Lunch Box", "Kitchen", 349, "lunchbox"),
  item("nonstick-tawa", "Non-stick Tawa", "Kitchen", 499, "tawa"),
  item("pressure-cooker-3l", "Pressure Cooker 3L", "Kitchen", 1299, "cooker"),
  item("storage-box", "Plastic Storage Box", "Storage", 199, "box"),
  item("hanger-pack", "Clothes Hangers Pack", "Storage", 149, "hanger"),
  item("bedside-lamp", "Bedside Lamp", "Lighting", 599, "lamp"),
  item("fairy-lights", "Fairy Lights", "Lighting", 249, "led-strip"),
  item("vase", "Ceramic Vase", "Decor", 399, "vase"),
  item("steel-kadai", "Steel Kadai", "Kitchen", 699, "tawa"),
  item("underbed-box", "Underbed Storage Box", "Storage", 349, "box"),
]);

const stationery = many("stationery-books", "product", ["Stationery", "Books", "Art", "Office"], [
  item("notebook-a4", "A4 Notebook", "Stationery", 60, "notebook"),
  item("notebook-a5", "A5 Notebook", "Stationery", 40, "notebook"),
  item("pen-pack-10", "Ball Pen Pack (10)", "Stationery", 50, "pen"),
  item("pencil-pack", "HB Pencil Pack", "Stationery", 30, "pencil"),
  item("eraser-sharpener", "Eraser & Sharpener", "Stationery", 20, "eraser"),
  item("geometry-box", "Geometry Box", "Stationery", 80, "geometry"),
  item("long-notebook", "Long Register", "Stationery", 70, "notebook"),
  item("paperback-bestseller", "Paperback Bestseller", "Books", 299, "book"),
  item("exam-guide", "Board Exam Guide", "Books", 349, "book"),
  item("kids-story-book", "Kids Story Book", "Books", 149, "book"),
  item("sketch-book", "Sketch Book", "Art", 80, "sketch"),
  item("crayon-pack", "Crayon Pack", "Art", 55, "crayon"),
  item("colour-pencils", "Colour Pencil Set", "Art", 90, "pencil"),
  item("stapler", "Stapler + Pins", "Office", 70, "stapler"),
  item("file-folder", "Office File Folder", "Office", 40, "file"),
  item("a4-ream", "A4 Paper Ream", "Office", 320, "paper"),
  item("glue-stick", "Glue Stick", "Stationery", 25, "glue"),
  item("highlighter-pack", "Highlighter Pack", "Stationery", 60, "pen"),
  item("dictionary", "Pocket Dictionary", "Books", 199, "book"),
  item("watercolour-set", "Watercolour Set", "Art", 149, "crayon"),
  item("punching-machine", "Punching Machine", "Office", 90, "stapler"),
]);

const bakery: CatalogFile = {
  categorySlug: "bakery-sweets",
  kind: "dish",
  filters: ["Breads", "Cakes", "Indian sweets", "Namkeen"],
  items: [
    item("bread-loaf", "White Bread Loaf", "Breads", 40, "bread", { veg: true }),
    item("brown-bread", "Brown Bread", "Breads", 50, "bread", { veg: true }),
    item("pav-pack", "Pav Pack", "Breads", 30, "pav", { veg: true }),
    item("bun", "Sweet Bun", "Breads", 15, "bun", { veg: true }),
    item("croissant", "Butter Croissant", "Breads", 45, "croissant", { veg: true }),
    item("black-forest", "Black Forest Slice", "Cakes", 80, "cake", { veg: true }),
    item("chocolate-pastry", "Chocolate Pastry", "Cakes", 70, "cake", { veg: true }),
    item("pineapple-cake-500g", "Pineapple Cake", "Cakes", 350, "cake", { qty: "500 g", veg: true }),
    item("cupcake", "Cupcake", "Cakes", 40, "cupcake", { veg: true }),
    item("gulab-jamun", "Gulab Jamun", "Indian sweets", 180, "sweet", { qty: "500 g", veg: true }),
    item("rasgulla", "Rasgulla", "Indian sweets", 160, "sweet", { qty: "500 g", veg: true }),
    item("jalebi", "Jalebi", "Indian sweets", 140, "sweet", { qty: "250 g", veg: true }),
    item("laddu", "Besan Laddu", "Indian sweets", 200, "laddu", { qty: "500 g", veg: true }),
    item("barfi", "Kaju Barfi", "Indian sweets", 450, "barfi", { qty: "250 g", veg: true }),
    item("peda", "Mathura Peda", "Indian sweets", 220, "peda", { qty: "250 g", veg: true }),
    item("samosa", "Samosa", "Namkeen", 20, "samosa", { veg: true }),
    item("kachori", "Kachori", "Namkeen", 25, "samosa", { veg: true }),
    item("mixture-250g", "Namkeen Mixture", "Namkeen", 80, "namkeen", { qty: "250 g", veg: true }),
    item("khari", "Khari Biscuit", "Namkeen", 60, "biscuit", { veg: true }),
    item("nankhatai", "Nankhatai", "Namkeen", 90, "biscuit", { veg: true }),
    item("multigrain-bread", "Multigrain Bread", "Breads", 60, "bread", { veg: true }),
    item("kulcha", "Kulcha Pack", "Breads", 40, "pav", { veg: true }),
    item("fruit-cake", "Fruit Cake Slice", "Cakes", 70, "cake", { veg: true }),
    item("red-velvet", "Red Velvet Slice", "Cakes", 90, "cake", { veg: true }),
    item("muffin-choc", "Chocolate Muffin", "Cakes", 50, "cupcake", { veg: true }),
    item("rasmalai", "Rasmalai", "Indian sweets", 240, "sweet", { qty: "4 pcs", veg: true }),
    item("soan-papdi", "Soan Papdi", "Indian sweets", 120, "sweet", { qty: "250 g", veg: true }),
    item("kalakand", "Kalakand", "Indian sweets", 200, "barfi", { qty: "250 g", veg: true }),
    item("bhujia-250g", "Bikaneri Bhujia", "Namkeen", 70, "namkeen", { qty: "250 g", veg: true }),
    item("mathri", "Mathri", "Namkeen", 80, "namkeen", { qty: "250 g", veg: true }),
  ],
};

const restaurant: CatalogFile = {
  categorySlug: "restaurant-food",
  kind: "dish",
  filters: [
    "Starters",
    "Breads & rice",
    "Veg mains",
    "Non-veg mains",
    "Chinese",
    "South Indian",
    "Thalis",
    "Desserts",
    "Drinks",
  ],
  items: [
    item("paneer-tikka", "Paneer Tikka", "Starters", 220, "dish-veg", { veg: true }),
    item("veg-spring-roll", "Veg Spring Roll", "Starters", 140, "spring-roll", { veg: true }),
    item("tomato-soup", "Tomato Soup", "Starters", 90, "soup", { veg: true }),
    item("sweet-corn-soup", "Sweet Corn Soup", "Starters", 100, "soup", { veg: true }),
    item("papad", "Roasted Papad", "Starters", 20, "papad", { veg: true }),
    item("hara-bhara-kabab", "Hara Bhara Kabab", "Starters", 160, "dish-veg", { veg: true }),
    item("chicken-tikka", "Chicken Tikka", "Starters", 260, "dish-nonveg", { veg: false }),
    item("tandoori-chicken", "Tandoori Chicken", "Starters", 320, "dish-nonveg", { veg: false }),
    item("roti", "Tandoori Roti", "Breads & rice", 15, "roti", { veg: true }),
    item("butter-roti", "Butter Roti", "Breads & rice", 20, "roti", { veg: true }),
    item("naan", "Plain Naan", "Breads & rice", 30, "naan", { veg: true }),
    item("butter-naan", "Butter Naan", "Breads & rice", 40, "naan", { veg: true }),
    item("garlic-naan", "Garlic Naan", "Breads & rice", 50, "naan", { veg: true }),
    item("laccha-paratha", "Laccha Paratha", "Breads & rice", 45, "paratha", { veg: true }),
    item("aloo-paratha", "Aloo Paratha", "Breads & rice", 60, "paratha", { veg: true }),
    item("steamed-rice", "Steamed Rice", "Breads & rice", 70, "rice-plate", { veg: true }),
    item("jeera-rice", "Jeera Rice", "Breads & rice", 90, "rice-plate", { veg: true }),
    item("veg-pulao", "Veg Pulao", "Breads & rice", 120, "rice-plate", { veg: true }),
    item("dal-tadka", "Dal Tadka", "Veg mains", 140, "dal-dish", { veg: true }),
    item("dal-makhani", "Dal Makhani", "Veg mains", 180, "dal-dish", { veg: true }),
    item("paneer-butter-masala", "Paneer Butter Masala", "Veg mains", 220, "dish-veg", { veg: true }),
    item("palak-paneer", "Palak Paneer", "Veg mains", 200, "dish-veg", { veg: true }),
    item("kadai-paneer", "Kadai Paneer", "Veg mains", 220, "dish-veg", { veg: true }),
    item("mix-veg", "Mix Veg", "Veg mains", 160, "dish-veg", { veg: true }),
    item("aloo-gobi", "Aloo Gobi", "Veg mains", 150, "dish-veg", { veg: true }),
    item("chole", "Chole", "Veg mains", 140, "dish-veg", { veg: true }),
    item("rajma", "Rajma", "Veg mains", 150, "dish-veg", { veg: true }),
    item("malai-kofta", "Malai Kofta", "Veg mains", 210, "dish-veg", { veg: true }),
    item("butter-chicken", "Butter Chicken", "Non-veg mains", 280, "dish-nonveg", { veg: false }),
    item("chicken-curry", "Chicken Curry", "Non-veg mains", 240, "dish-nonveg", { veg: false }),
    item("kadai-chicken", "Kadai Chicken", "Non-veg mains", 260, "dish-nonveg", { veg: false }),
    item("egg-curry", "Egg Curry", "Non-veg mains", 160, "dish-egg", { veg: false }),
    item("mutton-curry", "Mutton Curry", "Non-veg mains", 360, "dish-nonveg", { veg: false }),
    item("fish-curry", "Fish Curry", "Non-veg mains", 280, "dish-nonveg", { veg: false }),
    item("chicken-biryani", "Chicken Biryani", "Non-veg mains", 220, "biryani", { veg: false }),
    item("mutton-biryani", "Mutton Biryani", "Non-veg mains", 280, "biryani", { veg: false }),
    item("veg-biryani", "Veg Biryani", "Veg mains", 180, "biryani", { veg: true }),
    item("veg-fried-rice", "Veg Fried Rice", "Chinese", 140, "fried-rice", { veg: true }),
    item("chicken-fried-rice", "Chicken Fried Rice", "Chinese", 170, "fried-rice", { veg: false }),
    item("veg-hakka-noodles", "Veg Hakka Noodles", "Chinese", 140, "noodles", { veg: true }),
    item("chilli-paneer", "Chilli Paneer", "Chinese", 200, "dish-veg", { veg: true }),
    item("veg-manchurian", "Veg Manchurian", "Chinese", 180, "manchurian", { veg: true }),
    item("chilli-chicken", "Chilli Chicken", "Chinese", 240, "dish-nonveg", { veg: false }),
    item("idli-sambar", "Idli Sambar", "South Indian", 60, "idli", { veg: true }),
    item("medu-vada", "Medu Vada", "South Indian", 50, "vada", { veg: true }),
    item("masala-dosa", "Masala Dosa", "South Indian", 90, "dosa", { veg: true }),
    item("plain-dosa", "Plain Dosa", "South Indian", 70, "dosa", { veg: true }),
    item("rava-dosa", "Rava Dosa", "South Indian", 95, "dosa", { veg: true }),
    item("uttapam", "Onion Uttapam", "South Indian", 90, "uttapam", { veg: true }),
    item("veg-thali", "Veg Thali", "Thalis", 150, "thali", { veg: true }),
    item("special-thali", "Special Veg Thali", "Thalis", 220, "thali", { veg: true }),
    item("nonveg-thali", "Non-veg Thali", "Thalis", 250, "thali-nonveg", { veg: false }),
    item("executive-thali", "Executive Thali", "Thalis", 280, "thali", { veg: true }),
    item("gulab-jamun-2pc", "Gulab Jamun (2 pcs)", "Desserts", 50, "sweet", { veg: true }),
    item("rasgulla-2pc", "Rasgulla (2 pcs)", "Desserts", 50, "sweet", { veg: true }),
    item("kheer", "Rice Kheer", "Desserts", 70, "kheer", { veg: true }),
    item("ice-cream-cup", "Ice Cream Cup", "Desserts", 60, "icecream", { veg: true }),
    item("masala-chai", "Masala Chai", "Drinks", 20, "chai", { veg: true }),
    item("filter-coffee", "Filter Coffee", "Drinks", 30, "coffee-cup", { veg: true }),
    item("lassi", "Sweet Lassi", "Drinks", 50, "lassi", { veg: true }),
    item("chaas", "Chaas", "Drinks", 30, "lassi", { veg: true }),
    item("fresh-lime-soda", "Fresh Lime Soda", "Drinks", 40, "lime", { veg: true }),
    item("cold-drink-can", "Cold Drink Can", "Drinks", 40, "drink", { veg: true }),
    item("buttermilk", "Masala Chaas", "Drinks", 35, "lassi", { veg: true }),
    item("jaljeera", "Jaljeera", "Drinks", 30, "lime", { veg: true }),
    item("veg-seekh", "Veg Seekh Kabab", "Starters", 180, "dish-veg", { veg: true }),
    item("stuffed-kulcha", "Amritsari Kulcha", "Breads & rice", 70, "naan", { veg: true }),
    item("baingan-bharta", "Baingan Bharta", "Veg mains", 160, "dish-veg", { veg: true }),
    item("chicken-do-pyaza", "Chicken Do Pyaza", "Non-veg mains", 260, "dish-nonveg", { veg: false }),
    item("schezwan-fried-rice", "Schezwan Fried Rice", "Chinese", 160, "fried-rice", { veg: true }),
    item("mysore-masala-dosa", "Mysore Masala Dosa", "South Indian", 110, "dosa", { veg: true }),
    item("mini-thali", "Mini Veg Thali", "Thalis", 120, "thali", { veg: true }),
    item("gajar-halwa", "Gajar Halwa", "Desserts", 80, "sweet", { veg: true }),
    item("nimbu-pani", "Nimbu Pani", "Drinks", 30, "lime", { veg: true }),
  ],
};

const cafe: CatalogFile = {
  categorySlug: "cafe-beverages",
  kind: "dish",
  filters: ["Coffee", "Tea", "Cold", "Snacks"],
  items: [
    item("espresso", "Espresso", "Coffee", 80, "coffee-cup", { veg: true }),
    item("americano", "Americano", "Coffee", 100, "coffee-cup", { veg: true }),
    item("cappuccino", "Cappuccino", "Coffee", 120, "coffee-cup", { veg: true }),
    item("latte", "Cafe Latte", "Coffee", 130, "coffee-cup", { veg: true }),
    item("mocha", "Cafe Mocha", "Coffee", 150, "coffee-cup", { veg: true }),
    item("filter-coffee-cafe", "South Indian Filter Coffee", "Coffee", 70, "coffee-cup", { veg: true }),
    item("masala-chai-cafe", "Masala Chai", "Tea", 40, "chai", { veg: true }),
    item("ginger-tea", "Ginger Tea", "Tea", 40, "chai", { veg: true }),
    item("green-tea", "Green Tea", "Tea", 50, "chai", { veg: true }),
    item("cold-coffee", "Cold Coffee", "Cold", 140, "cold-coffee", { veg: true }),
    item("iced-latte", "Iced Latte", "Cold", 150, "cold-coffee", { veg: true }),
    item("lemon-iced-tea", "Lemon Iced Tea", "Cold", 90, "lime", { veg: true }),
    item("fresh-lime", "Fresh Lime", "Cold", 60, "lime", { veg: true }),
    item("smoothie", "Mango Smoothie", "Cold", 160, "smoothie", { veg: true }),
    item("sandwich-veg", "Veg Sandwich", "Snacks", 90, "sandwich", { veg: true }),
    item("grilled-sandwich", "Grilled Sandwich", "Snacks", 120, "sandwich", { veg: true }),
    item("maggi-bowl", "Masala Maggi Bowl", "Snacks", 80, "noodle", { veg: true }),
    item("french-fries", "French Fries", "Snacks", 90, "fries", { veg: true }),
    item("garlic-bread", "Garlic Bread", "Snacks", 80, "bread", { veg: true }),
    item("brownie", "Chocolate Brownie", "Snacks", 90, "brownie", { veg: true }),
    item("muffin", "Muffin", "Snacks", 70, "cupcake", { veg: true }),
    item("cookie", "Chocolate Cookie", "Snacks", 40, "biscuit", { veg: true }),
    item("cortado", "Cortado", "Coffee", 110, "coffee-cup", { veg: true }),
    item("elaichi-chai", "Elaichi Chai", "Tea", 45, "chai", { veg: true }),
    item("cold-cocoa", "Iced Cocoa", "Cold", 130, "cold-coffee", { veg: true }),
    item("veg-puff", "Veg Puff", "Snacks", 40, "samosa", { veg: true }),
  ],
};

const jewellery = many("jewellery", "product", ["Earrings", "Necklaces", "Bangles", "Rings"], [
  item("gold-plated-earrings", "Gold Plated Earrings", "Earrings", 1299, "earrings"),
  item("jhumka", "Jhumka Earrings", "Earrings", 499, "earrings"),
  item("studs", "Stone Studs", "Earrings", 299, "earrings"),
  item("silver-chain", "Silver Chain", "Necklaces", 899, "necklace"),
  item("mangalsutra-fashion", "Fashion Mangalsutra", "Necklaces", 699, "necklace"),
  item("pendant-set", "Pendant Set", "Necklaces", 799, "necklace"),
  item("bangle-set", "Bangle Set", "Bangles", 499, "bangles"),
  item("kada", "Kada", "Bangles", 399, "bangles"),
  item("bracelet", "Bracelet", "Bangles", 349, "bracelet"),
  item("ring-adjustable", "Adjustable Ring", "Rings", 199, "ring"),
  item("toe-rings", "Toe Rings Pair", "Rings", 149, "ring"),
  item("nose-pin", "Nose Pin", "Rings", 99, "nosepin"),
  item("chandbali", "Chandbali Earrings", "Earrings", 599, "earrings"),
  item("oxidised-necklace", "Oxidised Necklace", "Necklaces", 449, "necklace"),
  item("meenakari-bangles", "Meenakari Bangles", "Bangles", 399, "bangles"),
  item("couple-rings", "Couple Rings", "Rings", 349, "ring"),
  item("anklet", "Silver Anklet Pair", "Bangles", 299, "bracelet"),
  item("maang-tikka", "Maang Tikka", "Necklaces", 249, "necklace"),
  item("pearl-studs", "Pearl Studs", "Earrings", 199, "earrings"),
  item("statement-ring", "Statement Ring", "Rings", 249, "ring"),
]);

const gifts = many("gifts-flowers", "product", ["Flowers", "Gifts", "Chocolates", "Cards"], [
  item("rose-bouquet", "Rose Bouquet", "Flowers", 399, "bouquet"),
  item("mixed-bouquet", "Mixed Flower Bouquet", "Flowers", 449, "bouquet"),
  item("garland", "Flower Garland", "Flowers", 150, "garland"),
  item("gift-hamper", "Gift Hamper", "Gifts", 799, "hamper"),
  item("teddy", "Soft Toy", "Gifts", 349, "teddy"),
  item("photo-frame-gift", "Photo Frame", "Gifts", 249, "frame"),
  item("mug-gift", "Printed Mug", "Gifts", 199, "mug"),
  item("dairy-milk-silk", "Cadbury Dairy Milk Silk", "Chocolates", 90, "chocolate"),
  item("ferrero-t16", "Ferrero Rocher 16", "Chocolates", 549, "chocolate"),
  item("greeting-card", "Greeting Card", "Cards", 40, "card"),
  item("gift-wrap", "Gift Wrap Sheet", "Cards", 30, "wrap"),
  item("orchid-bunch", "Orchid Bunch", "Flowers", 349, "bouquet"),
  item("money-plant", "Money Plant Gift", "Gifts", 199, "plant"),
  item("scented-candle", "Scented Candle", "Gifts", 249, "candle"),
  item("kitkat-pack", "KitKat Pack", "Chocolates", 80, "chocolate"),
  item("5star-pack", "5 Star Pack", "Chocolates", 60, "chocolate"),
  item("birthday-card", "Birthday Card", "Cards", 50, "card"),
  item("gift-bag", "Gift Bag", "Cards", 40, "wrap"),
  item("dry-fruit-box", "Dry Fruit Gift Box", "Gifts", 599, "hamper"),
  item("rakhi-set", "Rakhi Set", "Gifts", 99, "card"),
]);

function serviceCatalog(
  slug: string,
  filters: string[],
  rows: CatalogItem[],
): CatalogFile {
  return many(slug, "service", filters, rows);
}

const plumbers = serviceCatalog("plumbers", ["Repairs", "Install"], [
  item("tap-repair", "Tap repair", "Repairs", 150, "service"),
  item("pipe-leakage", "Pipe leakage fix", "Repairs", 350, "service"),
  item("flush-repair", "Flush tank repair", "Repairs", 250, "service"),
  item("drain-unblock", "Drain unblock", "Repairs", 400, "service"),
  item("mixer-repair", "Mixer tap repair", "Repairs", 300, "service"),
  item("geyser-install", "Geyser installation", "Install", 500, "service"),
  item("western-commode-install", "Commode installation", "Install", 800, "service"),
  item("water-tank-clean", "Overhead tank cleaning", "Repairs", 700, "service"),
]);

const electricians = serviceCatalog("electricians", ["Repairs", "Install"], [
  item("fan-light", "Fan / light repair", "Repairs", 180, "service"),
  item("switchboard", "Switchboard fix", "Repairs", 250, "service"),
  item("mcb-replace", "MCB replacement", "Repairs", 300, "service"),
  item("inverter-check", "Inverter check", "Repairs", 350, "service"),
  item("fan-install", "Ceiling fan installation", "Install", 250, "service"),
  item("tube-install", "Tube light installation", "Install", 150, "service"),
  item("wiring-point", "New electrical point", "Install", 400, "service"),
  item("doorbell-fix", "Doorbell repair", "Repairs", 150, "service"),
]);

const carpenters = serviceCatalog("carpenters-furniture", ["Repairs", "Install"], [
  item("door-hinge", "Door hinge repair", "Repairs", 299, "service"),
  item("shelf-install", "Wall shelf install", "Install", 499, "service"),
  item("wardrobe-repair", "Wardrobe repair", "Repairs", 450, "service"),
  item("bed-assembly", "Bed assembly", "Install", 600, "service"),
  item("lock-replace", "Door lock replacement", "Repairs", 250, "service"),
  item("kitchen-handle", "Kitchen handle fix", "Repairs", 180, "service"),
  item("table-repair", "Table repair", "Repairs", 350, "service"),
  item("curtain-rod", "Curtain rod install", "Install", 350, "service"),
]);

const salons = serviceCatalog("salons-grooming", ["Hair", "Beard", "Women"], [
  item("haircut", "Haircut", "Hair", 250, "service"),
  item("hair-spa", "Hair spa", "Hair", 700, "service"),
  item("hair-color", "Hair colour", "Hair", 900, "service"),
  item("beard-trim", "Beard trim", "Beard", 150, "service"),
  item("shave", "Shave", "Beard", 120, "service"),
  item("cleanup", "Face cleanup", "Women", 500, "service"),
  item("threading", "Threading", "Women", 40, "service"),
  item("waxing-arms", "Arms waxing", "Women", 250, "service"),
  item("bridal-makeup", "Party makeup", "Women", 1500, "service"),
]);

const tailoring = serviceCatalog("tailoring-alterations", ["Alter", "Stitch"], [
  item("alteration", "Pant / shirt alteration", "Alter", 120, "service"),
  item("blouse-stitch", "Blouse stitching", "Stitch", 450, "service"),
  item("suit-stitch", "Salwar suit stitching", "Stitch", 700, "service"),
  item("fall-pico", "Saree fall & pico", "Alter", 150, "service"),
  item("zip-replace", "Zip replacement", "Alter", 80, "service"),
  item("button-fix", "Button stitching", "Alter", 40, "service"),
  item("hem-jeans", "Jeans hem", "Alter", 100, "service"),
  item("shirt-stitch", "Shirt stitching", "Stitch", 500, "service"),
]);

const cooks = serviceCatalog("cooks-catering", ["Home", "Party"], [
  item("one-meal", "One meal (4 people)", "Home", 600, "service"),
  item("full-day-cook", "Full day cooking", "Home", 1200, "service"),
  item("tiffin-monthly", "Monthly tiffin (veg)", "Home", 3500, "service"),
  item("party-catering-20", "Party catering (20 plates)", "Party", 4000, "service"),
  item("pooja-prasad", "Pooja prasad cooking", "Home", 800, "service"),
  item("weekend-cook", "Weekend cook (2 meals)", "Home", 900, "service"),
  item("birthday-catering", "Birthday catering (30 plates)", "Party", 5500, "service"),
  item("pooja-lunch", "Pooja lunch catering", "Party", 3000, "service"),
]);

const cleaning = serviceCatalog("cleaning-pest-control", ["Clean", "Pest"], [
  item("home-deep-clean", "Home deep clean", "Clean", 1499, "service"),
  item("bathroom-clean", "Bathroom deep clean", "Clean", 499, "service"),
  item("kitchen-clean", "Kitchen deep clean", "Clean", 699, "service"),
  item("sofa-clean", "Sofa shampooing", "Clean", 799, "service"),
  item("pest-control", "General pest control", "Pest", 999, "service"),
  item("termite-control", "Termite treatment", "Pest", 2499, "service"),
  item("carpet-clean", "Carpet shampooing", "Clean", 699, "service"),
  item("cockroach-control", "Cockroach treatment", "Pest", 799, "service"),
]);

const acRepair = serviceCatalog("ac-appliance-repair", ["AC", "Appliance"], [
  item("ac-gas-fill", "AC Gas Fill", "AC", 1800, "service"),
  item("ac-service", "AC wet service", "AC", 599, "service"),
  item("ac-install", "AC installation", "AC", 1500, "service"),
  item("ac-uninstall", "AC uninstallation", "AC", 700, "service"),
  item("fridge-repair", "Fridge repair visit", "Appliance", 399, "service"),
  item("wm-repair", "Washing machine repair", "Appliance", 399, "service"),
  item("microwave-repair", "Microwave repair", "Appliance", 349, "service"),
  item("ac-filter-clean", "AC filter clean", "AC", 299, "service"),
]);

const painters = serviceCatalog("painters", ["Interior", "Touch-up"], [
  item("room-paint", "Single room painting", "Interior", 2500, "service"),
  item("full-house-paint", "1BHK interior painting", "Interior", 12000, "service"),
  item("wall-putty-job", "Wall putty + primer", "Interior", 1800, "service"),
  item("touch-up", "Wall touch-up", "Touch-up", 500, "service"),
  item("wood-polish", "Wood polish", "Touch-up", 800, "service"),
  item("2bhk-paint", "2BHK interior painting", "Interior", 18000, "service"),
  item("ceiling-paint", "Ceiling painting", "Interior", 2200, "service"),
  item("damp-patch", "Damp patch repair", "Touch-up", 700, "service"),
]);

const movers = serviceCatalog("movers-packers", ["Local", "Pack"], [
  item("local-shift-1bhk", "1BHK local shifting", "Local", 4500, "service"),
  item("local-shift-2bhk", "2BHK local shifting", "Local", 7000, "service"),
  item("pack-only", "Packing only", "Pack", 1500, "service"),
  item("mini-truck", "Mini truck within city", "Local", 1200, "service"),
  item("loading-unloading", "Loading & unloading labour", "Local", 800, "service"),
  item("local-shift-3bhk", "3BHK local shifting", "Local", 9500, "service"),
  item("carton-pack", "Carton packing", "Pack", 80, "service"),
  item("fragile-pack", "Fragile item packing", "Pack", 400, "service"),
]);

const maid = serviceCatalog("maid-labour", ["Home", "Labour"], [
  item("maid-daily", "Daily house help (per day)", "Home", 400, "service"),
  item("maid-monthly", "Part-time maid (monthly)", "Home", 3500, "service"),
  item("cook-maid", "Cook + utensils (per day)", "Home", 500, "service"),
  item("labour-half-day", "Helper labour half day", "Labour", 450, "service"),
  item("labour-full-day", "Helper labour full day", "Labour", 700, "service"),
  item("maid-weekly", "Weekly deep clean help", "Home", 800, "service"),
  item("utensil-help", "Utensil washing (per day)", "Home", 250, "service"),
  item("loading-labour", "Loading labour (per person)", "Labour", 500, "service"),
]);

const catalogs: CatalogFile[] = [
  grocery,
  fruits,
  pharmacy,
  electronics,
  fashion,
  footwear,
  hardware,
  homeDecor,
  stationery,
  bakery,
  restaurant,
  cafe,
  jewellery,
  gifts,
  plumbers,
  electricians,
  carpenters,
  salons,
  tailoring,
  cooks,
  cleaning,
  acRepair,
  painters,
  movers,
  maid,
];

const PLACEHOLDER_COLORS: Record<string, string> = {
  "dairy-milk": "#7EB6D9",
  "dairy-curd": "#F3E6C4",
  "dairy-paneer": "#F5F0D8",
  "dairy-butter": "#F4C430",
  "dairy-cheese": "#F2D16B",
  "dairy-ghee": "#E6B422",
  atta: "#E2C58A",
  rice: "#F4EFE2",
  poha: "#E8D5A3",
  suji: "#EBD9A8",
  sugar: "#F7F4EA",
  dal: "#C9842A",
  oil: "#D4A017",
  salt: "#EEF2F5",
  spice: "#C45C26",
  biscuit: "#C4A574",
  noodle: "#D8A35A",
  chips: "#E6B325",
  namkeen: "#C9842A",
  tea: "#6B3F1D",
  coffee: "#4A2C14",
  "health-drink": "#8B5A2B",
  drink: "#C0392B",
  water: "#7EC8E3",
  soap: "#7FBF7F",
  shampoo: "#6FA8DC",
  toothpaste: "#E8F4FF",
  personal: "#D7BDE2",
  detergent: "#5DADE2",
  dishwash: "#58D68D",
  cleaner: "#48C9B0",
  agarbatti: "#AF7AC5",
  matches: "#E74C3C",
  bags: "#85929E",
  tissue: "#F5F5F5",
  tomato: "#E74C3C",
  onion: "#C39BD3",
  potato: "#F5CBA7",
  chilli: "#1E8449",
  capsicum: "#27AE60",
  carrot: "#E67E22",
  cucumber: "#58D68D",
  cauliflower: "#F8F5E6",
  cabbage: "#7DCEA0",
  brinjal: "#6C3483",
  bhindi: "#1E8449",
  lauki: "#82E0AA",
  ginger: "#D7A35A",
  garlic: "#F5F0E1",
  lemon: "#F7DC6F",
  banana: "#F4D03F",
  apple: "#C0392B",
  orange: "#E67E22",
  mango: "#F5B041",
  papaya: "#F5B041",
  pomegranate: "#922B21",
  grapes: "#6C3483",
  watermelon: "#1E8449",
  guava: "#7DCEA0",
  leafy: "#1E8449",
  coconut: "#6E2C00",
  tablet: "#F4F6F7",
  balm: "#1ABC9C",
  spray: "#5DADE2",
  sachet: "#F8C471",
  bandage: "#F5B7B1",
  cotton: "#FBFCFC",
  antiseptic: "#1ABC9C",
  thermometer: "#85929E",
  cream: "#F5CBA7",
  facewash: "#82E0AA",
  sanitizer: "#85C1E9",
  diaper: "#AED6F1",
  baby: "#F5B7B1",
  "baby-food": "#F9E79F",
  cable: "#34495E",
  earbuds: "#2C3E50",
  speaker: "#1C2833",
  powerbank: "#2E86C1",
  charger: "#5D6D7E",
  phonecase: "#7F8C8D",
  screenguard: "#D5D8DC",
  gadget: "#5D6D7E",
  memory: "#F4D03F",
  shirt: "#5DADE2",
  jeans: "#1A5276",
  kurta: "#E67E22",
  pant: "#5D6D7E",
  kurti: "#AF7AC5",
  saree: "#C0392B",
  dupatta: "#D7BDE2",
  innerwear: "#D5D8DC",
  shoes: "#1C2833",
  sandals: "#A04000",
  slippers: "#7B241C",
  "formal-shoes": "#1C2833",
  heels: "#922B21",
  hammer: "#7B7D7D",
  screwdriver: "#B03A2E",
  pliers: "#7F8C8D",
  tape: "#F4D03F",
  spanner: "#95A5A6",
  saw: "#922B21",
  knife: "#5D6D7E",
  allen: "#85929E",
  nails: "#95A5A6",
  screws: "#7F8C8D",
  hinge: "#AAB7B8",
  lock: "#B7950B",
  wire: "#E67E22",
  switch: "#F4F6F7",
  socket: "#D5D8DC",
  mcb: "#E74C3C",
  bulb: "#F7DC6F",
  tube: "#FCF3CF",
  extension: "#F5B041",
  holder: "#FDEBD0",
  pipe: "#7F8C8D",
  "pipe-fitting": "#95A5A6",
  tap: "#5DADE2",
  paint: "#E74C3C",
  brush: "#A04000",
  roller: "#1ABC9C",
  putty: "#F5CBA7",
  sandpaper: "#D7BDE2",
  glue: "#F5B041",
  lamp: "#F7DC6F",
  "led-strip": "#5DADE2",
  frame: "#A04000",
  cushion: "#AF7AC5",
  mat: "#6E2C00",
  curtain: "#5DADE2",
  plant: "#1E8449",
  clock: "#2C3E50",
  bottle: "#85929E",
  lunchbox: "#5DADE2",
  tawa: "#1C2833",
  cooker: "#7F8C8D",
  box: "#F5CBA7",
  hanger: "#D5D8DC",
  notebook: "#5DADE2",
  pen: "#1A5276",
  pencil: "#F4D03F",
  eraser: "#F5B7B1",
  geometry: "#85929E",
  book: "#6C3483",
  sketch: "#F8F5E6",
  crayon: "#E74C3C",
  stapler: "#7F8C8D",
  file: "#F5B041",
  paper: "#FBFCFC",
  bread: "#E6B0AA",
  pav: "#F5CBA7",
  bun: "#E5B87A",
  croissant: "#E6B0AA",
  cake: "#E8DAEF",
  cupcake: "#F5B7B1",
  sweet: "#F5B041",
  laddu: "#E67E22",
  barfi: "#F9E79F",
  peda: "#E5B87A",
  samosa: "#D4A017",
  "dish-veg": "#27AE60",
  "dish-nonveg": "#C0392B",
  "spring-roll": "#F5B041",
  soup: "#E67E22",
  papad: "#F5CBA7",
  roti: "#E5B87A",
  naan: "#F5CBA7",
  paratha: "#D4A017",
  "rice-plate": "#F4EFE2",
  "dal-dish": "#C9842A",
  "dish-egg": "#F7DC6F",
  biryani: "#C45C26",
  "fried-rice": "#F4EFE2",
  noodles: "#D8A35A",
  manchurian: "#922B21",
  idli: "#F8F5E6",
  vada: "#E5B87A",
  dosa: "#F5CBA7",
  uttapam: "#E6B0AA",
  thali: "#27AE60",
  "thali-nonveg": "#C0392B",
  kheer: "#F9E79F",
  icecream: "#AED6F1",
  chai: "#6B3F1D",
  "coffee-cup": "#4A2C14",
  lassi: "#F5CBA7",
  lime: "#F7DC6F",
  "cold-coffee": "#4A2C14",
  smoothie: "#F5B041",
  sandwich: "#F5CBA7",
  fries: "#F4D03F",
  brownie: "#6E2C00",
  earrings: "#F7DC6F",
  necklace: "#B7950B",
  bangles: "#E67E22",
  bracelet: "#AF7AC5",
  ring: "#F4D03F",
  nosepin: "#D5D8DC",
  bouquet: "#C0392B",
  garland: "#F5B7B1",
  hamper: "#AF7AC5",
  teddy: "#E6B0AA",
  mug: "#5DADE2",
  chocolate: "#6E2C00",
  card: "#F5B7B1",
  wrap: "#AF7AC5",
  service: "#C45C26",
};

function hexRgb(hex: string) {
  const value = hex.replace("#", "");
  return {
    r: Number.parseInt(value.slice(0, 2), 16),
    g: Number.parseInt(value.slice(2, 4), 16),
    b: Number.parseInt(value.slice(4, 6), 16),
  };
}

const CRC_TABLE = Uint32Array.from({ length: 256 }, (_, index) => {
  let crc = index;
  for (let i = 0; i < 8; i += 1) {
    crc = crc & 1 ? 0xedb88320 ^ (crc >>> 1) : crc >>> 1;
  }
  return crc >>> 0;
});

function crc32(bytes: Buffer) {
  let crc = 0xffffffff;
  for (const byte of bytes) {
    crc = CRC_TABLE[(crc ^ byte) & 0xff] ^ (crc >>> 8);
  }
  return (crc ^ 0xffffffff) >>> 0;
}

function pngChunk(type: string, data: Buffer) {
  const typeBytes = Buffer.from(type);
  const length = Buffer.alloc(4);
  length.writeUInt32BE(data.length);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([typeBytes, data])));
  return Buffer.concat([length, typeBytes, data, crc]);
}

function pngFor(key: string) {
  const { r, g, b } = hexRgb(PLACEHOLDER_COLORS[key] ?? "#C45C26");
  const width = 160;
  const height = 160;
  const rows: Buffer[] = [];
  for (let y = 0; y < height; y += 1) {
    const row = Buffer.alloc(1 + width * 3);
    const inner = y > 24 && y < 120 && true;
    for (let x = 0; x < width; x += 1) {
      const inBlock = inner && x > 24 && x < 136;
      row[1 + x * 3] = inBlock ? r : 0xf7;
      row[2 + x * 3] = inBlock ? g : 0xf1;
      row[3 + x * 3] = inBlock ? b : 0xe8;
    }
    rows.push(row);
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 2;
  const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  return Buffer.concat([
    signature,
    pngChunk("IHDR", ihdr),
    pngChunk("IDAT", deflateSync(Buffer.concat(rows))),
    pngChunk("IEND", Buffer.alloc(0)),
  ]);
}

function assertCatalogs() {
  const skus = new Set<string>();
  for (const catalog of catalogs) {
    if (catalog.items.length === 0) {
      throw new Error(`${catalog.categorySlug} has no items`);
    }
    for (const row of catalog.items) {
      if (skus.has(row.sku)) {
        throw new Error(`Duplicate sku ${row.sku}`);
      }
      skus.add(row.sku);
      if (!catalog.filters.includes(row.section)) {
        throw new Error(
          `${catalog.categorySlug}: section ${row.section} missing from filters`,
        );
      }
    }
  }
}

const here = dirname(fileURLToPath(import.meta.url));
const jsonDir = here;
const imageDir = join(here, "../../../../static/master-catalog");

assertCatalogs();
mkdirSync(imageDir, { recursive: true });
for (const leftover of readdirSync(imageDir)) {
  if (leftover.endsWith(".svg")) unlinkSync(join(imageDir, leftover));
}

const images = new Set<string>();
for (const catalog of catalogs) {
  writeFileSync(
    join(jsonDir, `${catalog.categorySlug}.json`),
    `${JSON.stringify(catalog, null, 2)}\n`,
  );
  for (const row of catalog.items) images.add(row.image);
}

for (const key of images) {
  writeFileSync(join(imageDir, `${key}.png`), pngFor(key));
}

console.log(
  `Wrote ${catalogs.length} catalogues (${catalogs.reduce((n, c) => n + c.items.length, 0)} items) and ${images.size} placeholders`,
);
