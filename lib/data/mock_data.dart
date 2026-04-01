import '../models/user.dart';
import '../models/product.dart';
import '../models/store.dart';
import '../models/order.dart';
import '../models/comment.dart';

class MockData {
  // Users
  static const currentUser = AppUser(
    id: 'u1',
    name: 'Ahmed Benali',
    email: 'ahmed@example.com',
    avatarUrl: 'AB',
    isMerchant: true,
    storeIds: ['s1'],
  );

  static const users = [
    currentUser,
    AppUser(
      id: 'u2',
      name: 'Sara Mokrani',
      email: 'sara@example.com',
      avatarUrl: 'SM',
    ),
    AppUser(
      id: 'u3',
      name: 'Youcef Hadj',
      email: 'youcef@example.com',
      avatarUrl: 'YH',
      isMerchant: true,
      storeIds: ['s2'],
    ),
  ];

  // Stores
  static const stores = [
    Store(
      id: 's1',
      name: 'TechZone DZ',
      description: 'Your one-stop shop for the latest tech gadgets and accessories. Quality products at competitive prices.',
      bannerUrl: 'tech',
      avatarUrl: 'TZ',
      rating: 4.8,
      followerCount: 1250,
      ownerId: 'u1',
    ),
    Store(
      id: 's2',
      name: 'Fashion House',
      description: 'Trendy fashion and accessories for the modern lifestyle. New arrivals every week!',
      bannerUrl: 'fashion',
      avatarUrl: 'FH',
      rating: 4.5,
      followerCount: 890,
      ownerId: 'u3',
    ),
    Store(
      id: 's3',
      name: 'Home & Living',
      description: 'Beautiful home decor and furniture to make your space feel like home.',
      bannerUrl: 'home',
      avatarUrl: 'HL',
      rating: 4.3,
      followerCount: 650,
      ownerId: 'u2',
    ),
    Store(
      id: 's4',
      name: 'SportFit Pro',
      description: 'Professional sports equipment and fitness gear for athletes.',
      bannerUrl: 'sport',
      avatarUrl: 'SF',
      rating: 4.6,
      followerCount: 430,
      ownerId: 'u2',
    ),
  ];

  // Products
  static final products = [
    Product(
      id: 'p1',
      name: 'Wireless Bluetooth Headphones',
      description: 'Premium noise-cancelling wireless headphones with 30-hour battery life. Features active noise cancellation, comfortable over-ear design, and crystal-clear audio quality.',
      price: 8500,
      imageUrl: 'headphones',
      storeId: 's1',
      storeName: 'TechZone DZ',
      storeAvatarUrl: 'TZ',
      category: 'Electronics',
      likes: 245,
      commentCount: 18,
      createdAt: DateTime(2025, 3, 15),
    ),
    Product(
      id: 'p2',
      name: 'Smart Watch Pro',
      description: 'Advanced smartwatch with health monitoring, GPS tracking, and 7-day battery life. Water-resistant up to 50m.',
      price: 15000,
      imageUrl: 'smartwatch',
      storeId: 's1',
      storeName: 'TechZone DZ',
      storeAvatarUrl: 'TZ',
      category: 'Electronics',
      likes: 189,
      commentCount: 24,
      createdAt: DateTime(2025, 3, 10),
    ),
    Product(
      id: 'p3',
      name: 'Leather Crossbody Bag',
      description: 'Elegant genuine leather crossbody bag with adjustable strap. Perfect for everyday use with multiple compartments.',
      price: 4200,
      imageUrl: 'bag',
      storeId: 's2',
      storeName: 'Fashion House',
      storeAvatarUrl: 'FH',
      category: 'Fashion',
      likes: 312,
      commentCount: 31,
      createdAt: DateTime(2025, 3, 12),
    ),
    Product(
      id: 'p4',
      name: 'Minimalist Desk Lamp',
      description: 'Modern LED desk lamp with touch control and adjustable brightness. USB charging port included.',
      price: 3500,
      imageUrl: 'lamp',
      storeId: 's3',
      storeName: 'Home & Living',
      storeAvatarUrl: 'HL',
      category: 'Home',
      likes: 156,
      commentCount: 12,
      createdAt: DateTime(2025, 3, 8),
    ),
    Product(
      id: 'p5',
      name: 'Running Shoes Ultra',
      description: 'Lightweight running shoes with responsive cushioning and breathable mesh upper. Designed for long-distance comfort.',
      price: 12000,
      imageUrl: 'shoes',
      storeId: 's4',
      storeName: 'SportFit Pro',
      storeAvatarUrl: 'SF',
      category: 'Sports',
      likes: 278,
      commentCount: 42,
      createdAt: DateTime(2025, 3, 14),
    ),
    // Blocked products
    Product(
      id: 'p6',
      name: 'Illegal Substance Pack',
      description: 'This product has been blocked.',
      price: 0,
      imageUrl: 'blocked',
      storeId: 's1',
      storeName: 'TechZone DZ',
      storeAvatarUrl: 'TZ',
      status: ProductStatus.blocked,
      blockReason: 'Illegal item detected',
      category: 'Blocked',
      createdAt: DateTime(2025, 3, 5),
    ),
    Product(
      id: 'p7',
      name: 'Ceramic Plant Pot Set',
      description: 'Set of 3 handcrafted ceramic plant pots in various sizes. Perfect for succulents and small plants.',
      price: 2800,
      imageUrl: 'plantpot',
      storeId: 's3',
      storeName: 'Home & Living',
      storeAvatarUrl: 'HL',
      category: 'Home',
      likes: 98,
      commentCount: 7,
      createdAt: DateTime(2025, 3, 6),
    ),
    Product(
      id: 'p8',
      name: 'Vintage Sunglasses',
      description: 'Retro-style polarized sunglasses with UV400 protection. Classic design with modern lens technology.',
      price: 3200,
      imageUrl: 'sunglasses',
      storeId: 's2',
      storeName: 'Fashion House',
      storeAvatarUrl: 'FH',
      category: 'Fashion',
      likes: 201,
      commentCount: 15,
      createdAt: DateTime(2025, 3, 11),
    ),
    Product(
      id: 'p9',
      name: 'Weapon Replica Model',
      description: 'This product has been blocked.',
      price: 0,
      imageUrl: 'blocked',
      storeId: 's4',
      storeName: 'SportFit Pro',
      storeAvatarUrl: 'SF',
      status: ProductStatus.blocked,
      blockReason: 'Restricted category - weapons',
      category: 'Blocked',
      createdAt: DateTime(2025, 3, 3),
    ),
    Product(
      id: 'p10',
      name: 'USB-C Hub Adapter',
      description: '7-in-1 USB-C hub with HDMI, USB 3.0, SD card reader, and PD charging. Compatible with all USB-C devices.',
      price: 5500,
      imageUrl: 'usbhub',
      storeId: 's1',
      storeName: 'TechZone DZ',
      storeAvatarUrl: 'TZ',
      category: 'Electronics',
      likes: 167,
      commentCount: 20,
      createdAt: DateTime(2025, 3, 13),
    ),
    Product(
      id: 'p11',
      name: 'Yoga Mat Premium',
      description: 'Extra thick non-slip yoga mat with alignment lines. Eco-friendly TPE material, includes carrying strap.',
      price: 4500,
      imageUrl: 'yogamat',
      storeId: 's4',
      storeName: 'SportFit Pro',
      storeAvatarUrl: 'SF',
      category: 'Sports',
      likes: 134,
      commentCount: 9,
      createdAt: DateTime(2025, 3, 9),
    ),
    Product(
      id: 'p12',
      name: 'Silk Scarf Collection',
      description: 'Luxurious hand-painted silk scarf with vibrant patterns. Each piece is unique and comes in a gift box.',
      price: 6800,
      imageUrl: 'scarf',
      storeId: 's2',
      storeName: 'Fashion House',
      storeAvatarUrl: 'FH',
      category: 'Fashion',
      likes: 223,
      commentCount: 16,
      createdAt: DateTime(2025, 3, 7),
    ),
  ];

  // Comments
  static final comments = [
    Comment(
      id: 'c1',
      productId: 'p1',
      userName: 'Sara Mokrani',
      userAvatar: 'SM',
      text: 'Amazing sound quality! Best headphones I have ever used.',
      createdAt: DateTime(2025, 3, 16),
    ),
    Comment(
      id: 'c2',
      productId: 'p1',
      userName: 'Youcef Hadj',
      userAvatar: 'YH',
      text: 'Battery life is incredible. Highly recommended!',
      createdAt: DateTime(2025, 3, 17),
    ),
    Comment(
      id: 'c3',
      productId: 'p2',
      userName: 'Sara Mokrani',
      userAvatar: 'SM',
      text: 'Love the health tracking features. Very accurate.',
      createdAt: DateTime(2025, 3, 11),
    ),
    Comment(
      id: 'c4',
      productId: 'p3',
      userName: 'Ahmed Benali',
      userAvatar: 'AB',
      text: 'Beautiful craftsmanship. The leather quality is top notch.',
      createdAt: DateTime(2025, 3, 13),
    ),
    Comment(
      id: 'c5',
      productId: 'p5',
      userName: 'Ahmed Benali',
      userAvatar: 'AB',
      text: 'Super comfortable for marathon training!',
      createdAt: DateTime(2025, 3, 15),
    ),
    Comment(
      id: 'c6',
      productId: 'p5',
      userName: 'Youcef Hadj',
      userAvatar: 'YH',
      text: 'Great grip and lightweight. Perfect for daily runs.',
      createdAt: DateTime(2025, 3, 16),
    ),
    Comment(
      id: 'c7',
      productId: 'p4',
      userName: 'Sara Mokrani',
      userAvatar: 'SM',
      text: 'Perfect for my home office setup. The USB port is a nice touch.',
      createdAt: DateTime(2025, 3, 9),
    ),
    Comment(
      id: 'c8',
      productId: 'p10',
      userName: 'Youcef Hadj',
      userAvatar: 'YH',
      text: 'Works perfectly with my MacBook. All ports function well.',
      createdAt: DateTime(2025, 3, 14),
    ),
  ];

  // Orders
  static final orders = [
    Order(
      id: 'ORD-001',
      items: [
        OrderItem(
          productId: 'p1',
          productName: 'Wireless Bluetooth Headphones',
          imageUrl: 'headphones',
          price: 8500,
          quantity: 1,
        ),
        OrderItem(
          productId: 'p10',
          productName: 'USB-C Hub Adapter',
          imageUrl: 'usbhub',
          price: 5500,
          quantity: 1,
        ),
      ],
      totalPrice: 14000,
      status: OrderStatus.delivered,
      createdAt: DateTime(2025, 2, 20),
      shippingAddress: '123 Rue Didouche Mourad, Algiers',
      paymentMethod: 'Cash on Delivery',
    ),
    Order(
      id: 'ORD-002',
      items: [
        OrderItem(
          productId: 'p5',
          productName: 'Running Shoes Ultra',
          imageUrl: 'shoes',
          price: 12000,
          quantity: 1,
        ),
      ],
      totalPrice: 12000,
      status: OrderStatus.shipped,
      createdAt: DateTime(2025, 3, 10),
      shippingAddress: '45 Boulevard Mohammed V, Oran',
      paymentMethod: 'Card',
    ),
    Order(
      id: 'ORD-003',
      items: [
        OrderItem(
          productId: 'p3',
          productName: 'Leather Crossbody Bag',
          imageUrl: 'bag',
          price: 4200,
          quantity: 1,
        ),
        OrderItem(
          productId: 'p8',
          productName: 'Vintage Sunglasses',
          imageUrl: 'sunglasses',
          price: 3200,
          quantity: 2,
        ),
      ],
      totalPrice: 10600,
      status: OrderStatus.placed,
      createdAt: DateTime(2025, 3, 18),
      shippingAddress: '78 Rue Ben M\'hidi, Constantine',
      paymentMethod: 'Cash on Delivery',
    ),
  ];

  // Product image colors (used to generate placeholder product images)
  static const Map<String, int> productColors = {
    'headphones': 0xFF6C63FF,
    'smartwatch': 0xFF2EC4B6,
    'bag': 0xFFE76F51,
    'lamp': 0xFFF4A261,
    'shoes': 0xFFE63946,
    'plantpot': 0xFF2D6A4F,
    'sunglasses': 0xFF457B9D,
    'usbhub': 0xFF264653,
    'yogamat': 0xFF7209B7,
    'scarf': 0xFFD62828,
    'blocked': 0xFF6B7280,
  };

  // Product image icons
  static const Map<String, int> productIcons = {
    'headphones': 0xe310, // Icons.headphones
    'smartwatch': 0xe6cb, // Icons.watch
    'bag': 0xf37c, // Icons.shopping_bag
    'lamp': 0xe3a5, // Icons.light
    'shoes': 0xf6ba, // Icons.directions_run
    'plantpot': 0xe559, // Icons.yard
    'sunglasses': 0xf6c1, // Icons.visibility
    'usbhub': 0xe1e0, // Icons.usb
    'yogamat': 0xef3e, // Icons.fitness_center
    'scarf': 0xe0b1, // Icons.checkroom
    'blocked': 0xe14c, // Icons.block
  };
}
