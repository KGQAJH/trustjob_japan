// hrm_tax_utils.dart
class TaxDetail {
  final int incomeTax;
  final int localTax; 
  final int pension;
  final int healthInsurance;
  final int employmentInsurance;
  final int foodDeduction;
  final int cafeteriaDeduction;

  TaxDetail({
    required this.incomeTax,
    required this.localTax,
    required this.pension,
    required this.healthInsurance,
    required this.employmentInsurance,
    required this.foodDeduction,
    required this.cafeteriaDeduction,
  });

  int get totalDeductions => incomeTax + localTax + pension + healthInsurance + employmentInsurance + foodDeduction + cafeteriaDeduction;
}

class HrmTaxUtils {
  static double _calculateNationalPension(int salary) {
    const double rate = 0.045;
    const int minBase = 360000;
    const int maxBase = 5530000;
    final base = salary.clamp(minBase, maxBase);
    return (base * rate).floorToDouble();
  }

  static double _calculateHealthInsurance(int salary) {
    final health = salary * 0.03545;
    final longTermCare = health * 0.1281;
    return (health + longTermCare).floorToDouble();
  }

  static double _calculateEmploymentInsurance(int salary) {
    return (salary * 0.009).floorToDouble();
  }

  static double _calculateIncomeTax(int salary) {
    if (salary <= 12000000) {
      return salary * 0.06;
    } else if (salary <= 46000000) {
      return salary * 0.15 - 1080000;
    } else if (salary <= 88000000) {
      return salary * 0.24 - 5220000;
    } else if (salary <= 150000000) {
      return salary * 0.35 - 14900000;
    } else if (salary <= 300000000) {
      return salary * 0.38 - 19400000;
    } else {
      return salary * 0.4 - 25400000;
    }
  }

  static double _calculateLocalIncomeTax(double incomeTax) {
    return incomeTax * 0.1;
  }

  static double _calculateMealDeduction() => 100000;
  static double _calculateCafeteriaDeduction() => 30000;

  /// ✅ 외부에서 호출하는 유일한 함수
  static TaxDetail calculateAllDeductions({
    required int grossSalary,
    int foodDeduction = 0,
    int cafeteriaDeduction = 0,
  }) {
    final pension = _calculateNationalPension(grossSalary).floor();
    final health = _calculateHealthInsurance(grossSalary).floor();
    final employment = _calculateEmploymentInsurance(grossSalary).floor();
    final income = _calculateIncomeTax(grossSalary).floor();
    final local = _calculateLocalIncomeTax(income.toDouble()).floor();


    return TaxDetail(
      incomeTax: income,
      localTax: local,
      pension: pension,
      healthInsurance: health,
      employmentInsurance: employment,
      foodDeduction: foodDeduction,
      cafeteriaDeduction: cafeteriaDeduction,
    );
  }
}
