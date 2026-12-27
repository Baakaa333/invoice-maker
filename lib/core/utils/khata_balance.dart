enum KhataStanding { settled, receivable, payable }

class KhataBalance {
  const KhataBalance({required this.netAmount, required this.standing});

  final double netAmount;
  final KhataStanding standing;

  factory KhataBalance.compute({required double receivable, required double payable}) {
    final raw = ((receivable - payable) * 100).roundToDouble() / 100;
    if (raw > 0) return KhataBalance(netAmount: raw, standing: KhataStanding.receivable);
    if (raw < 0) return KhataBalance(netAmount: raw.abs(), standing: KhataStanding.payable);
    return const KhataBalance(netAmount: 0, standing: KhataStanding.settled);
  }
}