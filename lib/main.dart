import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'services/api_client.dart';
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
import 'screens/seller/seller_activation_screen.dart';   // ← new

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final authProvider = AuthProvider();
  // If the refresh token is rejected mid-session, ApiClient calls this so
  // the app drops back to the logged-out state immediately.
  ApiClient.onForcedLogout = () async => authProvider.logout();
  await authProvider.restoreSession();   // check saved token before first frame

  runApp(SocialMartApp(authProvider: authProvider));
}

class SocialMartApp extends StatelessWidget {
  final AuthProvider authProvider;
  const SocialMartApp({super.key, required this.authProvider});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),  // reuse same instance
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => StoreProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: MaterialApp(
        title: 'SocialMart',
        debugShowCheckedModeBanner: false,
        theme:     AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        // decide first screen based on restored session
        initialRoute: authProvider.isLoggedIn ? '/main' : '/',
        routes: {
          '/':            (_) => const SplashScreen(),
          '/login':       (_) => const LoginScreen(),
          '/register':    (_) => const RegisterScreen(),
          '/main':        (_) => const MainScreen(),
          '/product-detail':        (_) => const ProductDetailScreen(),
          '/store-profile':         (_) => const StoreProfileScreen(),
          '/checkout':              (_) => const CheckoutScreen(),
          '/order-tracking':        (_) => const OrderTrackingScreen(),
          '/orders':                (_) => const OrdersListScreen(),
          '/add-product':           (_) => const AddProductScreen(),
          '/document-processing':   (_) => const DocumentProcessingScreen(),
          '/seller-activation':     (_) => const SellerActivationScreen(),  // ← new
        },
      ),
    );
  }
}