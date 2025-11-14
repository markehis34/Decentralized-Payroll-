import { describe, it, expect, beforeEach } from 'vitest';
import { Cl } from '@stacks/transactions';

const accounts = {
  deployer: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM',
  company1: 'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5',
  company2: 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG',
  employee1: 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC',
  employee2: 'ST2NEB84ASENDXKYGJPQW86YXQCEFEX2ZQPG87ND',
  employee3: 'ST2REHHS5J3CERCRBEPMGH7921Q6PYKAADT7JP2VB',
};

describe('Decentralized Payroll Contract', () => {
  
  describe('Company Registration', () => {
    it('should register a new company', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Tech Corp')],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.uint(0));
    });

    it('should prevent duplicate company registration', () => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Tech Corp')],
        accounts.company1
      );
      
      const result = simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Another Corp')],
        accounts.company1
      );
      
      expect(result.result).toBeErr(Cl.uint(102)); // err-already-exists
    });

    it('should retrieve company details', () => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Startup Inc')],
        accounts.company2
      );
      
      const company = simnet.callReadOnlyFn(
        'payroll',
        'get-company-by-owner',
        [Cl.principal(accounts.company2)],
        accounts.company2
      );
      
      expect(company.result).toBeSome();
    });
  });

  describe('Treasury Management', () => {
    beforeEach(() => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Treasury Test Corp')],
        accounts.company1
      );
    });

    it('should allow company to deposit to treasury', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'deposit-to-treasury',
        [Cl.uint(0), Cl.uint(10000000), Cl.stringAscii('Initial funding')],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.bool(true));
    });

    it('should reject zero amount deposits', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'deposit-to-treasury',
        [Cl.uint(0), Cl.uint(0), Cl.stringAscii('Zero deposit')],
        accounts.company1
      );
      
      expect(result.result).toBeErr(Cl.uint(104)); // err-invalid-amount
    });

    it('should prevent unauthorized deposits', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'deposit-to-treasury',
        [Cl.uint(0), Cl.uint(5000000), Cl.stringAscii('Unauthorized')],
        accounts.company2
      );
      
      expect(result.result).toBeErr(Cl.uint(103)); // err-unauthorized
    });

    it('should track treasury balance correctly', () => {
      simnet.callPublicFn(
        'payroll',
        'deposit-to-treasury',
        [Cl.uint(0), Cl.uint(5000000), Cl.stringAscii('Deposit 1')],
        accounts.company1
      );
      
      const company = simnet.callReadOnlyFn(
        'payroll',
        'get-company',
        [Cl.uint(0)],
        accounts.company1
      );
      
      expect(company.result).toBeSome();
      const treasuryBalance = company.result.value.data['treasury-balance'];
      expect(treasuryBalance).toEqual(Cl.uint(5000000));
    });
  });

  describe('Employee Management', () => {
    beforeEach(() => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Employee Test Corp')],
        accounts.company1
      );
    });

    it('should add a new employee', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('John Doe'),
          Cl.stringAscii('Developer'),
          Cl.uint(500000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.uint(0));
    });

    it('should prevent duplicate employee addition', () => {
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('John Doe'),
          Cl.stringAscii('Developer'),
          Cl.uint(500000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
      
      const result = simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('John Doe Updated'),
          Cl.stringAscii('Senior Developer'),
          Cl.uint(600000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
      
      expect(result.result).toBeErr(Cl.uint(102)); // err-already-exists
    });

    it('should prevent unauthorized employee addition', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee2),
          Cl.stringAscii('Jane Smith'),
          Cl.stringAscii('Designer'),
          Cl.uint(450000),
          Cl.stringAscii('monthly')
        ],
        accounts.company2
      );
      
      expect(result.result).toBeErr(Cl.uint(103)); // err-unauthorized
    });

    it('should retrieve employee details', () => {
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('Alice Johnson'),
          Cl.stringAscii('Manager'),
          Cl.uint(700000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
      
      const employee = simnet.callReadOnlyFn(
        'payroll',
        'get-employee',
        [Cl.uint(0)],
        accounts.company1
      );
      
      expect(employee.result).toBeSome();
      expect(employee.result.value.data.name).toEqual(Cl.stringAscii('Alice Johnson'));
      expect(employee.result.value.data.salary).toEqual(Cl.uint(700000));
    });

    it('should update employee salary', () => {
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('Bob Wilson'),
          Cl.stringAscii('Engineer'),
          Cl.uint(500000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
      
      const result = simnet.callPublicFn(
        'payroll',
        'update-employee-salary',
        [Cl.uint(0), Cl.uint(600000)],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.bool(true));
      
      const employee = simnet.callReadOnlyFn(
        'payroll',
        'get-employee',
        [Cl.uint(0)],
        accounts.company1
      );
      
      expect(employee.result.value.data.salary).toEqual(Cl.uint(600000));
    });
  });

  describe('Payroll Processing', () => {
    beforeEach(() => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Payroll Corp')],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'deposit-to-treasury',
        [Cl.uint(0), Cl.uint(10000000), Cl.stringAscii('Payroll funding')],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('Charlie Brown'),
          Cl.stringAscii('Developer'),
          Cl.uint(500000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
    });

    it('should process payroll successfully', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'process-payroll',
        [Cl.uint(0), Cl.uint(1000), Cl.uint(2000)],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.uint(0));
    });

    it('should reject payroll with insufficient funds', () => {
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee2),
          Cl.stringAscii('High Earner'),
          Cl.stringAscii('Executive'),
          Cl.uint(50000000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
      
      const result = simnet.callPublicFn(
        'payroll',
        'process-payroll',
        [Cl.uint(1), Cl.uint(1000), Cl.uint(2000)],
        accounts.company1
      );
      
      expect(result.result).toBeErr(Cl.uint(105)); // err-insufficient-funds
    });

    it('should update employee total earned', () => {
      simnet.callPublicFn(
        'payroll',
        'process-payroll',
        [Cl.uint(0), Cl.uint(1000), Cl.uint(2000)],
        accounts.company1
      );
      
      const employee = simnet.callReadOnlyFn(
        'payroll',
        'get-employee',
        [Cl.uint(0)],
        accounts.company1
      );
      
      expect(employee.result.value.data['total-earned']).toEqual(Cl.uint(500000));
    });

    it('should reject invalid period', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'process-payroll',
        [Cl.uint(0), Cl.uint(3000), Cl.uint(2000)],
        accounts.company1
      );
      
      expect(result.result).toBeErr(Cl.uint(108)); // err-invalid-period
    });
  });

  describe('Salary Advances', () => {
    beforeEach(() => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Advance Corp')],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'deposit-to-treasury',
        [Cl.uint(0), Cl.uint(5000000), Cl.stringAscii('Funding')],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('David Lee'),
          Cl.stringAscii('Analyst'),
          Cl.uint(400000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
    });

    it('should allow employee to request advance', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'request-salary-advance',
        [Cl.uint(0), Cl.uint(150000), Cl.stringAscii('Emergency expense')],
        accounts.employee1
      );
      
      expect(result.result).toBeOk(Cl.uint(0));
    });

    it('should reject advance over 50% of salary', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'request-salary-advance',
        [Cl.uint(0), Cl.uint(250000), Cl.stringAscii('Too much')],
        accounts.employee1
      );
      
      expect(result.result).toBeErr(Cl.uint(104)); // err-invalid-amount
    });

    it('should approve salary advance', () => {
      simnet.callPublicFn(
        'payroll',
        'request-salary-advance',
        [Cl.uint(0), Cl.uint(150000), Cl.stringAscii('Medical bills')],
        accounts.employee1
      );
      
      const result = simnet.callPublicFn(
        'payroll',
        'approve-salary-advance',
        [Cl.uint(0), Cl.uint(0)],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.bool(true));
    });

    it('should update advance status to approved', () => {
      simnet.callPublicFn(
        'payroll',
        'request-salary-advance',
        [Cl.uint(0), Cl.uint(100000), Cl.stringAscii('House repair')],
        accounts.employee1
      );
      
      simnet.callPublicFn(
        'payroll',
        'approve-salary-advance',
        [Cl.uint(0), Cl.uint(0)],
        accounts.company1
      );
      
      const advance = simnet.callReadOnlyFn(
        'payroll',
        'get-salary-advance',
        [Cl.uint(0), Cl.uint(0)],
        accounts.company1
      );
      
      expect(advance.result.value.data.status).toEqual(Cl.stringAscii('approved'));
    });
  });

  describe('Deductions', () => {
    beforeEach(() => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Deduction Corp')],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('Emma Stone'),
          Cl.stringAscii('Accountant'),
          Cl.uint(550000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
    });

    it('should add deduction successfully', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'add-deduction',
        [
          Cl.uint(0),
          Cl.uint(50000),
          Cl.stringAscii('Tax withholding'),
          Cl.stringAscii('tax'),
          Cl.bool(true)
        ],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.uint(0));
    });

    it('should retrieve deduction details', () => {
      simnet.callPublicFn(
        'payroll',
        'add-deduction',
        [
          Cl.uint(0),
          Cl.uint(25000),
          Cl.stringAscii('Loan repayment'),
          Cl.stringAscii('loan'),
          Cl.bool(false)
        ],
        accounts.company1
      );
      
      const deduction = simnet.callReadOnlyFn(
        'payroll',
        'get-deduction',
        [Cl.uint(0), Cl.uint(0)],
        accounts.company1
      );
      
      expect(deduction.result).toBeSome();
      expect(deduction.result.value.data.amount).toEqual(Cl.uint(25000));
    });
  });

  describe('Bonuses', () => {
    beforeEach(() => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Bonus Corp')],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'deposit-to-treasury',
        [Cl.uint(0), Cl.uint(8000000), Cl.stringAscii('Bonus fund')],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('Frank Miller'),
          Cl.stringAscii('Sales'),
          Cl.uint(600000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
    });

    it('should add bonus successfully', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'add-bonus',
        [
          Cl.uint(0),
          Cl.uint(200000),
          Cl.stringAscii('Performance bonus'),
          Cl.stringAscii('performance')
        ],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.uint(0));
    });

    it('should pay bonus successfully', () => {
      simnet.callPublicFn(
        'payroll',
        'add-bonus',
        [
          Cl.uint(0),
          Cl.uint(150000),
          Cl.stringAscii('Year-end bonus'),
          Cl.stringAscii('annual')
        ],
        accounts.company1
      );
      
      const result = simnet.callPublicFn(
        'payroll',
        'pay-bonus',
        [Cl.uint(0), Cl.uint(0)],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.bool(true));
    });

    it('should prevent paying bonus twice', () => {
      simnet.callPublicFn(
        'payroll',
        'add-bonus',
        [
          Cl.uint(0),
          Cl.uint(100000),
          Cl.stringAscii('Referral bonus'),
          Cl.stringAscii('referral')
        ],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'pay-bonus',
        [Cl.uint(0), Cl.uint(0)],
        accounts.company1
      );
      
      const result = simnet.callPublicFn(
        'payroll',
        'pay-bonus',
        [Cl.uint(0), Cl.uint(0)],
        accounts.company1
      );
      
      expect(result.result).toBeErr(Cl.uint(109)); // err-already-paid
    });
  });

  describe('Employee Status Management', () => {
    beforeEach(() => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Status Corp')],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('Grace Park'),
          Cl.stringAscii('HR'),
          Cl.uint(480000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
    });

    it('should deactivate employee', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'deactivate-employee',
        [Cl.uint(0)],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.bool(true));
    });

    it('should reactivate employee', () => {
      simnet.callPublicFn(
        'payroll',
        'deactivate-employee',
        [Cl.uint(0)],
        accounts.company1
      );
      
      const result = simnet.callPublicFn(
        'payroll',
        'reactivate-employee',
        [Cl.uint(0)],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.bool(true));
    });
  });

  describe('Attendance Tracking', () => {
    beforeEach(() => {
      simnet.callPublicFn(
        'payroll',
        'register-company',
        [Cl.stringAscii('Attendance Corp')],
        accounts.company1
      );
      
      simnet.callPublicFn(
        'payroll',
        'add-employee',
        [
          Cl.uint(0),
          Cl.principal(accounts.employee1),
          Cl.stringAscii('Henry Ford'),
          Cl.stringAscii('Worker'),
          Cl.uint(400000),
          Cl.stringAscii('monthly')
        ],
        accounts.company1
      );
    });

    it('should record attendance', () => {
      const result = simnet.callPublicFn(
        'payroll',
        'record-attendance',
        [Cl.uint(0), Cl.uint(202401), Cl.uint(20), Cl.uint(2), Cl.uint(1)],
        accounts.company1
      );
      
      expect(result.result).toBeOk(Cl.bool(true));
    });

    it('should retrieve attendance records', () => {
      simnet.callPublicFn(
        'payroll',
        'record-attendance',
        [Cl.uint(0), Cl.uint(202401), Cl.uint(22), Cl.uint(0), Cl.uint(1)],
        accounts.company1
      );
      
      const attendance = simnet.callReadOnlyFn(
        'payroll',
        'get-employee-attendance',
        [Cl.uint(0), Cl.uint(202401)],
        accounts.company1
      );
      
      expect(attendance.result).toBeSome();
      expect(attendance.result.value.data['days-present']).toEqual(Cl.uint(22));
    });
  });
});