import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/receipts/receipt_history_screen.dart';

import 'providers/chat_provider.dart';
import 'providers/job_provider.dart';
import 'providers/transaction_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/receipt_provider.dart';

class FinancialApp extends StatelessWidget {
  const FinancialApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        /// AI CHAT STATE (conversation + memory)
        ChangeNotifierProvider<ChatProvider>(
          create: (_) => ChatProvider(),
        ),

        /// JOB RECOMMENDATION ENGINE
        ChangeNotifierProvider<JobProvider>(
          create: (_) => JobProvider(),
        ),

        /// TRANSACTION + SPENDING ENGINE
        ChangeNotifierProvider<TransactionProvider>(
          create: (_) => TransactionProvider()..loadData(),
        ),

        /// DASHBOARD AGGREGATION LAYER
        ChangeNotifierProvider<DashboardProvider>(
          create: (_) => DashboardProvider()..loadDashboard(),
        ),

        /// RECEIPT & SPENDING HISTORY
        ChangeNotifierProvider<ReceiptProvider>(
          create: (_) => ReceiptProvider(),
        ),
      ],

      child: MaterialApp(
        title: 'FinWise AI',

        debugShowCheckedModeBanner: false,

        /// THEME (light mode only)
        theme: AppTheme.lightTheme,
        themeMode: ThemeMode.light,

        /// IMPORTANT: scalable routing structure (future-proof)
        initialRoute: '/',

        routes: {
          '/': (context) => const HomeScreen(),
          '/receipts': (context) => const ReceiptHistoryScreen(),
        },

        /// PERFORMANCE IMPROVEMENT
        builder: (context, child) {
          return MediaQuery(
            /// prevents font scaling breaking UI layout (fintech apps usually lock this)
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.noScaling,
            ),
            child: child!,
          );
        },
      ),
    );
  }
}
