import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/product_provider.dart';
import 'providers/store_provider.dart';
import 'providers/order_provider.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/main/main_screen.dart';
import 'screens/product/product_detail_screen.dart';
import 'screens/store/store_profile_screen.dart';
import 'screens/checkout/checkout_screen.dart';
import 'screens/order/order_tracking_screen.dart';
import 'screens/order/orders_list_screen.dart';
import 'screens/merchant/add_product_screen.dart';
import 'screens/document/document_processing_screen.dart';

void main() {
  runApp(const SocialMartApp());
}

class SocialMartApp extends StatelessWidget {
  const SocialMartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => StoreProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: MaterialApp(
        title: 'SocialMart',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/main': (context) => const MainScreen(),
          '/product-detail': (context) => const ProductDetailScreen(),
          '/store-profile': (context) => const StoreProfileScreen(),
          '/checkout': (context) => const CheckoutScreen(),
          '/order-tracking': (context) => const OrderTrackingScreen(),
          '/orders': (context) => const OrdersListScreen(),
          '/add-product': (context) => const AddProductScreen(),
          '/document-processing': (context) => const DocumentProcessingScreen(),
        },
      ),
    );
  }
}
