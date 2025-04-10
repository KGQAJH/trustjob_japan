// utils/calculateSalary.js
function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value));
}

function calculateNationalPension(salary) {
  const rate = 0.045;
  const minBase = 360000;
  const maxBase = 5530000;
  const base = clamp(salary, minBase, maxBase);
  return Math.floor(base * rate);
}

function calculateHealthInsurance(salary) {
  const health = salary * 0.03545;
  const longTermCare = health * 0.1281;
  return Math.floor(health + longTermCare);
}

function calculateEmploymentInsurance(salary) {
  return Math.floor(salary * 0.009);
}

function calculateIncomeTax(salary) {
  if (salary <= 12000000) return salary * 0.06;
  if (salary <= 46000000) return salary * 0.15 - 1080000;
  if (salary <= 88000000) return salary * 0.24 - 5220000;
  if (salary <= 150000000) return salary * 0.35 - 14900000;
  if (salary <= 300000000) return salary * 0.38 - 19400000;
  return salary * 0.4 - 25400000;
}

function calculateLocalIncomeTax(incomeTax) {
  return incomeTax * 0.1;
}

function calculate({
  salaryType,       // 시급 | 일급 | 연봉
  baseAmount,       // 시급 or 일급 or 연봉
  workedHours,      // 총 근무 시간 (시급 전용)
  workingDays,      // 총 근무일 수 (일급 전용)
  fixedOvertime = 0,
  foodAllowance = 0,
  foodDeduction = 100000,
  cafeteriaDeduction = 30000
}) {
  let totalBasePay = 0;

  if (salaryType === '연봉') {
    baseAmount = Math.round(baseAmount / 12); // 연봉 → 월급 환산
    salaryType = '월급';
  }

  switch (salaryType) {
    case '시급':
      totalBasePay = baseAmount * workedHours;
      break;
    case '일급':
      totalBasePay = baseAmount * workingDays;
      break;
    case '월급': // 연봉에서 변환됨
      totalBasePay = baseAmount;
      break;
    default:
      throw new Error("지원하지 않는 급여 유형입니다: " + salaryType);
  }

  const totalPay = totalBasePay + fixedOvertime + foodAllowance;
  const incomeTax = Math.floor(calculateIncomeTax(totalBasePay));
  const localTax = Math.floor(calculateLocalIncomeTax(incomeTax));
  const pension = calculateNationalPension(totalBasePay);
  const healthInsurance = calculateHealthInsurance(totalBasePay);
  const employmentInsurance = calculateEmploymentInsurance(totalBasePay);

  const totalDeductions = incomeTax + localTax + pension + healthInsurance + employmentInsurance + foodDeduction + cafeteriaDeduction;
  const netPay = totalPay - totalDeductions;

  return {
    basePay: totalBasePay,
    fixedOvertime,
    foodAllowance,
    incomeTax,
    localTax,
    pension,
    healthInsurance,
    employmentInsurance,
    foodDeduction,
    cafeteriaDeduction,
    totalPay,
    totalDeductions,
    netPay
  };
}


module.exports = { calculate };
