class RecipientStats {
  final int totalDonations;
  final int totalMealsReceived;
  final int pendingDonations;
  final int deliveredDonations;
  final int totalDonors;

  RecipientStats({
    required this.totalDonations,
    required this.totalMealsReceived,
    required this.pendingDonations,
    required this.deliveredDonations,
    required this.totalDonors,
  });

  factory RecipientStats.fromJson(Map<String, dynamic> json) {
    return RecipientStats(
      totalDonations: json['total_donations'] as int? ?? 0,
      totalMealsReceived: json['total_meals_received'] as int? ?? 0,
      pendingDonations: json['pending_donations'] as int? ?? 0,
      deliveredDonations: json['delivered_donations'] as int? ?? 0,
      totalDonors: json['total_donors'] as int? ?? 0,
    );
  }

  factory RecipientStats.empty() {
    return RecipientStats(
      totalDonations: 0,
      totalMealsReceived: 0,
      pendingDonations: 0,
      deliveredDonations: 0,
      totalDonors: 0,
    );
  }
}
