class UIHelpers {
  static const Map<String, int> productColors = {
    'headphones': 0xFF6C63FF,
    'smartwatch': 0xFF2EC4B6,
    'bag':        0xFFE76F51,
    'lamp':       0xFFF4A261,
    'shoes':      0xFFE63946,
    'plantpot':   0xFF2D6A4F,
    'sunglasses': 0xFF457B9D,
    'usbhub':     0xFF264653,
    'yogamat':    0xFF7209B7,
    'scarf':      0xFFD62828,
    'blocked':    0xFF6B7280,
  };

  static const Map<String, int> productIcons = {
    'headphones': 0xe310, // Icons.headphones
    'smartwatch': 0xe6cb, // Icons.watch
    'bag':        0xf37c, // Icons.shopping_bag
    'lamp':       0xe3a5, // Icons.light
    'shoes':      0xf6ba, // Icons.directions_run
    'plantpot':   0xe559, // Icons.yard
    'sunglasses': 0xf6c1, // Icons.visibility
    'usbhub':     0xe1e0, // Icons.usb
    'yogamat':    0xef3e, // Icons.fitness_center
    'scarf':      0xe0b1, // Icons.checkroom
    'blocked':    0xe14c, // Icons.block
  };

  static int getColorForProduct(String? imageUrl) {
    if (imageUrl == null) return 0xFF9E9E9E; // grey
    return productColors[imageUrl] ?? 0xFF9E9E9E;
  }

  static int getIconForProduct(String? imageUrl) {
    if (imageUrl == null) return 0xe5cc; // category
    return productIcons[imageUrl] ?? 0xe5cc;
  }
}
