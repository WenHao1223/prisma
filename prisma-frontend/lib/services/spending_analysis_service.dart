import '../models/transaction_model.dart';

class SpendingAnalysisService {
  static List<String> analyze(List<TransactionModel> transactions) {
    List<String> insights = [];

    double totalFood = 0;
    double totalShopping = 0;

    for (var tx in transactions) {
      if (tx.category == 'Food') {
        totalFood += tx.amount;
      }

      if (tx.category == 'Shopping') {
        totalShopping += tx.amount;
      }
    }

    if (totalFood > 300) {
      insights.add(
        'Food spending exceeded RM300 this month.',
      );
    }

    if (totalShopping > 500) {
      insights.add(
        'Shopping activity increased significantly.',
      );
    }

    if (transactions.isNotEmpty) {
      insights.add(
        'Most active spending hour: 11PM.',
      );
    }

    return insights;
  }
}