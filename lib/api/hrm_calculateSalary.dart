import 'hrm_tax_utils.dart';


class SalaryDetail {
  final int basePay;
  final int fixedOvertime;
  final int foodAllowance;

  final int incomeTax;
  final int localTax;
  final int pension;
  final int healthInsurance;
  final int employmentInsurance;
  final int foodDeduction;
  final int cafeteriaDeduction;

  SalaryDetail({
    required this.basePay,
    required this.fixedOvertime,
    required this.foodAllowance,
    required this.incomeTax,
    required this.localTax,
    required this.pension,
    required this.healthInsurance,
    required this.employmentInsurance,
    required this.foodDeduction,
    required this.cafeteriaDeduction,
  });

  int get totalDeductions => incomeTax + localTax + pension + healthInsurance + employmentInsurance + foodDeduction + cafeteriaDeduction;

  int get totalPay => basePay + fixedOvertime + foodAllowance;
  int get netPay => totalPay - totalDeductions;

  Map<String, dynamic> toMap() => {
    "지급": {
      "기본급": basePay,
      "고정연장근무수당": fixedOvertime,
      "식대": foodAllowance,
    },
    "공제": {
      "소득세": incomeTax,
      "주민세": localTax,
      "국민연금": pension,
      "건강 보험": healthInsurance,
      "고용 보험": employmentInsurance,
      "식대(공제)": foodDeduction,
      "사내식당(공제)": cafeteriaDeduction,
    },
    "공제 총액": totalDeductions,
    "실지급액": netPay,
  };
}

class SalaryCalculator {
  static Future<SalaryDetail> calculate({
    required String salaryType, // 시급, 일급, 월급
    required int baseAmount,
    required int workedHours,
    int fixedOvertime = 0,
    int foodAllowance = 0,
    int foodDeduction = 0,
    int cafeteriaDeduction = 0,
  }) async {
    int totalBasePay = 0;

    switch (salaryType) {
      case '시급':
        totalBasePay = baseAmount * workedHours;
        break;
      case '일급':
        int workDays = (workedHours / 8).round();
        totalBasePay = baseAmount * workDays;
        break;
      case '월급':
        totalBasePay = baseAmount;
        break;
      default:
        throw Exception("지원하지 않는 급여 유형입니다: $salaryType");
    }

    int totalPayBeforeTax = totalBasePay + fixedOvertime + foodAllowance;

    final tax = HrmTaxUtils.calculateAllDeductions(
      grossSalary: totalPayBeforeTax,
      foodDeduction: foodDeduction,
      cafeteriaDeduction: cafeteriaDeduction,
    );

    return SalaryDetail(
      basePay: totalBasePay,
      fixedOvertime: fixedOvertime,
      foodAllowance: foodAllowance,
      incomeTax: tax.incomeTax,
      localTax: tax.localTax,
      pension: tax.pension,
      healthInsurance: tax.healthInsurance,
      employmentInsurance: tax.employmentInsurance,
      foodDeduction: tax.foodDeduction,
      cafeteriaDeduction: tax.cafeteriaDeduction,
    );
  }
}
