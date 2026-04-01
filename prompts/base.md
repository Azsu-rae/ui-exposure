Build a complete mobile android application prototype using Flutter for a “Social Marketplace Platform” that combines social media and e-commerce features.

IMPORTANT:

* This is a FRONTEND-ONLY prototype
* Do NOT implement any backend or real API calls
* Use mock/local data only
* Focus on UI/UX, navigation, and simulated behavior

---

## 🎯 PROJECT GOAL

Create a modern, interactive mobile app that demonstrates:

* Social media-style product discovery
* E-commerce flows (cart, checkout, orders)
* Merchant store management
* AI-powered document processing (UI simulation)
* AI-based illegal product detection (UI simulation)

The app should look like a real startup product.

---

## 👤 USER ROLES

1. Customer (default)
2. Merchant (can add products)

---

## 🧱 TECH REQUIREMENTS

* Flutter (latest stable)
* No backend, no API calls
* Use local mock data (Dart/JSON)
* State management: Provider or Riverpod
* Clean architecture:

---

## 📱 MAIN FEATURES & SCREENS

1️⃣ Splash Screen

* App logo
* Smooth fade/scale animation

---

2️⃣ Authentication Screens (UI ONLY)

* Login screen
* Register screen
* No real auth → just navigate to app

---

3️⃣ Main App with Bottom Navigation
Tabs:

* Home
* Search
* Cart
* Profile

---

🏠 4️⃣ HOME FEED (CORE SCREEN)

* Social media-style vertical feed
* Each item is a PRODUCT POST CARD:

Card contains:

* Product image
* Store name
* Product name
* Price
* Like button ❤️ (toggle)
* Comment button 💬
* Share button 🔗

---

🚫 BLOCKED PRODUCT UI (IMPORTANT)
If a product is flagged:

* Replace product card with:

⚠️ This product is not available
Reason: Policy violation (illegal or restricted item

* Display red warning card
* Optional "Learn More" button

---

🔍 5️⃣ SEARCH SCREEN

* Search bar (UI only)
* Grid of products
* Tap → Product details

---

🛍 6️⃣ PRODUCT DETAILS SCREEN

* Large product image
* Name, description, price
* Add to Cart button
* Buy Now button
* Comments section (mock)

---

🏬 7️⃣ STORE PROFILE SCREEN

* Store banner
* Store name
* Rating
* Follow button (toggle)
* Grid of store products

---

🛒 8️⃣ CART SCREEN

* List of products
* Quantity controls (+ / -)
* Remove item
* Total price calculation
* Checkout button

---

💳 9️⃣ CHECKOUT SCREEN (SIMULATED)

* Address input (UI)
* Payment options (Cash / Card)
* Confirm Order button

---

🚚 10️⃣ ORDER TRACKING SCREEN

* Stepper UI:

  * Order Placed
  * Shipped
  * Delivered
* Visual progress indicator

---

👤 11️⃣ PROFILE SCREEN

* User info (mock)
* My Orders
* My Stores (if merchant)
* Logout button (UI only)

---

🏪 12️⃣ MERCHANT: ADD PRODUCT SCREEN (VERY IMPORTANT)
Form fields:

* Product name
* Description
* Price
* Image upload (mock)

---

🤖 AI MODERATION SIMULATION (CRITICAL FEATURE)
When user clicks "Submit Product":

1. Show loading dialog:
   "Analyzing product with AI..."

2. After delay (1–2 seconds), show result:

IF APPROVED:
✔ Product Approved
"Your product has been published successfully"

IF BLOCKED:
❌ Product Rejected
"This product violates marketplace policies"

Reason examples:

* Illegal item detected
* Restricted category

---

🧠 MODERATION LOGIC (MOCK)
Simulate detection using simple rules:

* If product name contains:
  "drug", "weapon", "illegal"
  → mark as BLOCKED

Otherwise → APPROVED

---

🤖 13️⃣ AI DOCUMENT PROCESSING SCREEN

* Upload document button (mock)
* Show preview (placeholder image)
* Show extracted data (fake JSON)

Example:
{
"invoice_number": "12345",
"date": "2025-01-01",
"total": "5000 DA"
}

* Include "Processing..." animation

---

## 📦 MOCK DATA REQUIREMENTS

Create local mock data for:

* Users
* Stores
* Products (include some flagged/blocked ones)
* Orders
* Comments

---

## ⚙️ SIMULATED FUNCTIONALITY

* Like button toggles state
* Follow store toggles
* Add to cart updates local state
* Cart calculates total price
* Navigation works between all screens
* AI moderation is simulated (no backend)

---

## 🎨 UI DESIGN REQUIREMENTS

* Modern, clean UI (Instagram + e-commerce style)
* Material 3
* Rounded cards
* Soft shadows
* Consistent color palette
* Smooth animations
* Responsive design

---

## ✨ OPTIONAL ENHANCEMENTS

* Dark mode
* Hero animations for product transitions
* Skeleton loaders
* Toast/snackbar feedback

---

## 🎯 FINAL OUTPUT

Return a complete Flutter project that:

* Runs without backend
* Demonstrates full user flow
* Includes AI moderation simulation
* Includes document AI feature UI
* Looks like a production-ready prototype

--
