import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/database/app_database.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/addresses/data/address_repository.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'features/addresses/data/firestore_address_repository.dart';
import 'features/profile/data/firestore_profile_repository.dart';
import 'features/settings/data/composite_account_data_repository.dart';
import 'features/settings/data/firestore_account_data_repository.dart';
import 'features/wishlist/data/firestore_wishlist_repository.dart';

import 'features/addresses/presentation/address_provider.dart';
import 'features/auth/data/firebase_auth_gateway.dart';
import 'features/auth/presentation/auth_provider.dart';
import 'features/browsing/data/browsing_repository.dart';
import 'features/browsing/data/sqlite_browsing_repository.dart';
import 'features/browsing/presentation/browsing_provider.dart';
import 'features/cart/data/cart_repository.dart';
import 'features/cart/data/sqlite_cart_repository.dart';
import 'features/cart/presentation/cart_provider.dart';
import 'features/home/presentation/home_provider.dart';
import 'features/notifications/data/notifications_repository.dart';
import 'features/notifications/data/sqlite_notifications_repository.dart';
import 'features/notifications/presentation/notifications_provider.dart';
import 'features/orders/data/order_repository.dart';
import 'features/cart/data/firestore_cart_store.dart';
import 'features/cart/data/routing_cart_repository.dart';
import 'features/orders/data/firestore_order_repository.dart';
import 'features/orders/presentation/orders_provider.dart';
import 'features/products/data/api_product_repository.dart';
import 'features/products/data/product_repository.dart';
import 'features/products/presentation/product_list_provider.dart';
import 'features/profile/data/profile_repository.dart';

import 'features/profile/presentation/profile_provider.dart';
import 'features/reviews/data/reviews_repository.dart';
import 'features/reviews/data/sqlite_reviews_repository.dart';
import 'features/reviews/presentation/my_reviews_provider.dart';
import 'features/settings/data/account_data_repository.dart';
import 'features/settings/data/sqlite_account_data_repository.dart';
import 'features/settings/data/sqlite_settings_repository.dart';
import 'features/settings/presentation/settings_provider.dart';
import 'features/shell/app_shell.dart';
import 'features/shell/shell_tabs.dart';

import 'features/wishlist/data/wishlist_repository.dart';
import 'features/wishlist/presentation/wishlist_provider.dart';
import 'firebase_options.dart';

class AppDependencies {
  final ProductRepository products;
  final CartRepository carts;
  final AddressRepository addresses;
  final WishlistRepository wishlist;
  final ProfileRepository profile;
  final OrderRepository orders;
  final BrowsingRepository browsing;
  final ReviewsRepository reviews;
  final NotificationsRepository notifications;
  final AccountDataRepository accountData;
  final AuthProvider auth;
  final SettingsProvider settings;

  const AppDependencies({
    required this.products,
    required this.carts,
    required this.addresses,
    required this.wishlist,
    required this.profile,
    required this.orders,
    required this.browsing,
    required this.reviews,
    required this.notifications,
    required this.accountData,
    required this.auth,
    required this.settings,
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final api = ApiClient();

  final authProvider = AuthProvider(FirebaseAuthGateway());

  final firestore = FirebaseFirestore.instance;

  final settings = SettingsProvider(
    SqliteSettingsRepository(() => AppDatabase.instance.database),
  );
  await settings.load();

  unawaited(authProvider.restore());

  runApp(
    ShopLiteApp(
      deps: AppDependencies(
        products: ApiProductRepository(api),
        carts: RoutingCartRepository(
          local: SqliteCartRepository(() => AppDatabase.instance.database),
          cloud: FirestoreCartStore(firestore),
        ),
        addresses: FirestoreAddressRepository(firestore),
        wishlist: FirestoreWishlistRepository(firestore),
        profile: FirestoreProfileRepository(firestore),
        orders: FirestoreOrderRepository(firestore),
        browsing: SqliteBrowsingRepository(() => AppDatabase.instance.database),
        reviews: SqliteReviewsRepository(() => AppDatabase.instance.database),
        notifications: SqliteNotificationsRepository(
          () => AppDatabase.instance.database,
        ),
        accountData: CompositeAccountDataRepository([
          FirestoreAccountDataRepository(firestore),
          SqliteAccountDataRepository(() => AppDatabase.instance.database),
        ]),
        auth: authProvider,
        settings: settings,
      ),
    ),
  );
}

class ShopLiteApp extends StatelessWidget {
  final AppDependencies deps;

  const ShopLiteApp({super.key, required this.deps});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ProductRepository>.value(value: deps.products),
        Provider<OrderRepository>.value(value: deps.orders),
        Provider<AccountDataRepository>.value(value: deps.accountData),
        ChangeNotifierProvider<AuthProvider>.value(value: deps.auth),
        ChangeNotifierProvider<SettingsProvider>.value(value: deps.settings),
        ChangeNotifierProvider(create: (_) => ShellTabs()),
        ChangeNotifierProvider(
          create: (context) =>
              ProductListProvider(context.read<ProductRepository>())..load(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              HomeProvider(context.read<ProductRepository>())..load(),
        ),

        ChangeNotifierProvider(
          lazy: false,
          create: (context) =>
              CartProvider(deps.carts, context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) =>
              AddressProvider(deps.addresses, context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) =>
              WishlistProvider(deps.wishlist, context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) =>
              ProfileProvider(deps.profile, context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) =>
              OrdersProvider(deps.orders, context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) =>
              BrowsingProvider(deps.browsing, context.read<AuthProvider>()),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) =>
              MyReviewsProvider(deps.reviews, context.read<AuthProvider>()),
        ),

        ChangeNotifierProvider(
          lazy: false,
          create: (context) => NotificationsProvider(
            deps.notifications,
            context.read<OrdersProvider>(),
            context.read<AuthProvider>(),
          ),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, child) {
          return MaterialApp(
            title: 'ShopLite',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(Brightness.light),
            darkTheme: buildAppTheme(Brightness.dark),
            themeMode: settings.themeMode,
            builder: (context, child) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final colors = isDark ? AppColors.dark : AppColors.light;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                  systemNavigationBarColor: colors.surface,
                  systemNavigationBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                ),
                child: child!,
              );
            },
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
