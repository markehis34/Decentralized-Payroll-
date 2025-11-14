;; Decentralized Payroll Smart Contract
;; A comprehensive payroll management system on the blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-invalid-employee (err u107))
(define-constant err-invalid-period (err u108))
(define-constant err-already-paid (err u109))
(define-constant err-not-active (err u110))
(define-constant err-invalid-percentage (err u111))
(define-constant err-no-pending-salary (err u112))
(define-constant err-company-not-found (err u113))

;; Data Variables
(define-data-var company-nonce uint u0)
(define-data-var employee-nonce uint u0)
(define-data-var payroll-nonce uint u0)
(define-data-var time-counter uint u0)

;; Data Maps

;; Companies
(define-map companies
  { company-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    treasury-balance: uint,
    total-employees: uint,
    total-paid: uint,
    is-active: bool,
    registered-at: uint
  }
)

(define-map company-by-owner
  { owner: principal }
  { company-id: uint }
)

;; Employees
(define-map employees
  { employee-id: uint }
  {
    wallet: principal,
    company-id: uint,
    name: (string-ascii 100),
    position: (string-ascii 50),
    salary: uint,
    payment-frequency: (string-ascii 20),
    is-active: bool,
    joined-at: uint,
    total-earned: uint
  }
)

(define-map employee-by-wallet
  { wallet: principal, company-id: uint }
  { employee-id: uint }
)

(define-map company-employees
  { company-id: uint, index: uint }
  { employee-id: uint }
)

;; Payroll Records
(define-map payroll-records
  { payroll-id: uint }
  {
    employee-id: uint,
    company-id: uint,
    amount: uint,
    period-start: uint,
    period-end: uint,
    status: (string-ascii 20),
    paid-at: uint,
    payment-type: (string-ascii 30),
    notes: (string-ascii 200)
  }
)

(define-map employee-payrolls
  { employee-id: uint, index: uint }
  { payroll-id: uint }
)

(define-map employee-payroll-count
  { employee-id: uint }
  { count: uint }
)

;; Salary advances
(define-map salary-advances
  { employee-id: uint, advance-index: uint }
  {
    amount: uint,
    requested-at: uint,
    approved-at: uint,
    status: (string-ascii 20),
    reason: (string-ascii 200)
  }
)

(define-map employee-advance-count
  { employee-id: uint }
  { count: uint }
)

;; Deductions
(define-map deductions
  { employee-id: uint, deduction-index: uint }
  {
    amount: uint,
    reason: (string-ascii 100),
    deduction-type: (string-ascii 30),
    applied-at: uint,
    is-recurring: bool
  }
)

(define-map employee-deduction-count
  { employee-id: uint }
  { count: uint }
)

;; Bonuses
(define-map bonuses
  { employee-id: uint, bonus-index: uint }
  {
    amount: uint,
    reason: (string-ascii 100),
    bonus-type: (string-ascii 30),
    awarded-at: uint,
    paid: bool
  }
)

(define-map employee-bonus-count
  { employee-id: uint }
  { count: uint }
)

;; Pending salary payments (accumulator)
(define-map pending-salaries
  { employee-id: uint }
  { 
    amount: uint,
    last-calculated: uint
  }
)

;; Payment schedule tracking
(define-map last-payment-time
  { employee-id: uint }
  { timestamp: uint }
)

;; Company treasury deposits
(define-map treasury-deposits
  { company-id: uint, deposit-index: uint }
  {
    amount: uint,
    deposited-by: principal,
    deposited-at: uint,
    purpose: (string-ascii 100)
  }
)

(define-map company-deposit-count
  { company-id: uint }
  { count: uint }
)

;; Payroll statistics
(define-map company-stats
  { company-id: uint }
  {
    total-payroll-runs: uint,
    total-bonuses-paid: uint,
    total-advances-given: uint,
    total-deductions: uint
  }
)

;; Employee performance tracking
(define-map employee-attendance
  { employee-id: uint, period: uint }
  {
    days-present: uint,
    days-absent: uint,
    days-leave: uint
  }
)

;; Read-only functions

(define-read-only (get-current-time)
  (var-get time-counter)
)

(define-read-only (get-company (company-id uint))
  (map-get? companies { company-id: company-id })
)

(define-read-only (get-company-by-owner (owner principal))
  (match (map-get? company-by-owner { owner: owner })
    company-ref (get-company (get company-id company-ref))
    none
  )
)

(define-read-only (get-employee (employee-id uint))
  (map-get? employees { employee-id: employee-id })
)

(define-read-only (get-employee-by-wallet (wallet principal) (company-id uint))
  (match (map-get? employee-by-wallet { wallet: wallet, company-id: company-id })
    employee-ref (get-employee (get employee-id employee-ref))
    none
  )
)

(define-read-only (get-company-employee (company-id uint) (index uint))
  (match (map-get? company-employees { company-id: company-id, index: index })
    employee-ref (get-employee (get employee-id employee-ref))
    none
  )
)

(define-read-only (get-payroll-record (payroll-id uint))
  (map-get? payroll-records { payroll-id: payroll-id })
)

(define-read-only (get-employee-payroll (employee-id uint) (index uint))
  (match (map-get? employee-payrolls { employee-id: employee-id, index: index })
    payroll-ref (get-payroll-record (get payroll-id payroll-ref))
    none
  )
)

(define-read-only (get-employee-payroll-count (employee-id uint))
  (default-to u0 (get count (map-get? employee-payroll-count { employee-id: employee-id })))
)

(define-read-only (get-pending-salary (employee-id uint))
  (map-get? pending-salaries { employee-id: employee-id })
)

(define-read-only (get-salary-advance (employee-id uint) (advance-index uint))
  (map-get? salary-advances { employee-id: employee-id, advance-index: advance-index })
)

(define-read-only (get-employee-advance-count (employee-id uint))
  (default-to u0 (get count (map-get? employee-advance-count { employee-id: employee-id })))
)

(define-read-only (get-deduction (employee-id uint) (deduction-index uint))
  (map-get? deductions { employee-id: employee-id, deduction-index: deduction-index })
)

(define-read-only (get-employee-deduction-count (employee-id uint))
  (default-to u0 (get count (map-get? employee-deduction-count { employee-id: employee-id })))
)

(define-read-only (get-bonus (employee-id uint) (bonus-index uint))
  (map-get? bonuses { employee-id: employee-id, bonus-index: bonus-index })
)

(define-read-only (get-employee-bonus-count (employee-id uint))
  (default-to u0 (get count (map-get? employee-bonus-count { employee-id: employee-id })))
)

(define-read-only (get-last-payment-time (employee-id uint))
  (map-get? last-payment-time { employee-id: employee-id })
)

(define-read-only (get-company-stats (company-id uint))
  (default-to 
    { total-payroll-runs: u0, total-bonuses-paid: u0, total-advances-given: u0, total-deductions: u0 }
    (map-get? company-stats { company-id: company-id })
  )
)

(define-read-only (get-employee-attendance (employee-id uint) (period uint))
  (map-get? employee-attendance { employee-id: employee-id, period: period })
)

(define-read-only (get-treasury-deposit (company-id uint) (deposit-index uint))
  (map-get? treasury-deposits { company-id: company-id, deposit-index: deposit-index })
)

(define-read-only (get-company-deposit-count (company-id uint))
  (default-to u0 (get count (map-get? company-deposit-count { company-id: company-id })))
)

;; Private functions

(define-private (is-company-owner (company-id uint) (caller principal))
  (match (get-company company-id)
    company (is-eq (get owner company) caller)
    false
  )
)

;; Public functions

(define-public (advance-time (units uint))
  (begin
    (var-set time-counter (+ (var-get time-counter) units))
    (ok (var-get time-counter))
  )
)

(define-public (register-company (name (string-ascii 100)))
  (let
    (
      (company-id (var-get company-nonce))
      (existing-company (map-get? company-by-owner { owner: tx-sender }))
    )
    (asserts! (is-none existing-company) err-already-exists)
    
    (map-set companies
      { company-id: company-id }
      {
        owner: tx-sender,
        name: name,
        treasury-balance: u0,
        total-employees: u0,
        total-paid: u0,
        is-active: true,
        registered-at: (var-get time-counter)
      }
    )
    
    (map-set company-by-owner
      { owner: tx-sender }
      { company-id: company-id }
    )
    
    (map-set company-stats
      { company-id: company-id }
      {
        total-payroll-runs: u0,
        total-bonuses-paid: u0,
        total-advances-given: u0,
        total-deductions: u0
      }
    )
    
    (map-set company-deposit-count
      { company-id: company-id }
      { count: u0 }
    )
    
    (var-set company-nonce (+ company-id u1))
    
    (ok company-id)
  )
)

(define-public (deposit-to-treasury (company-id uint) (amount uint) (purpose (string-ascii 100)))
  (let
    (
      (company (unwrap! (get-company company-id) err-company-not-found))
      (deposit-count (get-company-deposit-count company-id))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    (asserts! (get is-active company) err-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set companies
      { company-id: company-id }
      (merge company {
        treasury-balance: (+ (get treasury-balance company) amount)
      })
    )
    
    (map-set treasury-deposits
      { company-id: company-id, deposit-index: deposit-count }
      {
        amount: amount,
        deposited-by: tx-sender,
        deposited-at: (var-get time-counter),
        purpose: purpose
      }
    )
    
    (map-set company-deposit-count
      { company-id: company-id }
      { count: (+ deposit-count u1) }
    )
    
    (ok true)
  )
)

(define-public (add-employee
                (company-id uint)
                (wallet principal)
                (name (string-ascii 100))
                (position (string-ascii 50))
                (salary uint)
                (payment-frequency (string-ascii 20)))
  (let
    (
      (employee-id (var-get employee-nonce))
      (company (unwrap! (get-company company-id) err-company-not-found))
      (existing-employee (map-get? employee-by-wallet { wallet: wallet, company-id: company-id }))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    (asserts! (is-none existing-employee) err-already-exists)
    (asserts! (> salary u0) err-invalid-amount)
    
    (map-set employees
      { employee-id: employee-id }
      {
        wallet: wallet,
        company-id: company-id,
        name: name,
        position: position,
        salary: salary,
        payment-frequency: payment-frequency,
        is-active: true,
        joined-at: (var-get time-counter),
        total-earned: u0
      }
    )
    
    (map-set employee-by-wallet
      { wallet: wallet, company-id: company-id }
      { employee-id: employee-id }
    )
    
    (map-set company-employees
      { company-id: company-id, index: (get total-employees company) }
      { employee-id: employee-id }
    )
    
    (map-set companies
      { company-id: company-id }
      (merge company {
        total-employees: (+ (get total-employees company) u1)
      })
    )
    
    (map-set employee-payroll-count
      { employee-id: employee-id }
      { count: u0 }
    )
    
    (map-set employee-advance-count
      { employee-id: employee-id }
      { count: u0 }
    )
    
    (map-set employee-deduction-count
      { employee-id: employee-id }
      { count: u0 }
    )
    
    (map-set employee-bonus-count
      { employee-id: employee-id }
      { count: u0 }
    )
    
    (map-set last-payment-time
      { employee-id: employee-id }
      { timestamp: (var-get time-counter) }
    )
    
    (var-set employee-nonce (+ employee-id u1))
    
    (ok employee-id)
  )
)

(define-public (update-employee-salary (employee-id uint) (new-salary uint))
  (let
    (
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (company-id (get company-id employee))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    (asserts! (> new-salary u0) err-invalid-amount)
    (asserts! (get is-active employee) err-not-active)
    
    (map-set employees
      { employee-id: employee-id }
      (merge employee { salary: new-salary })
    )
    
    (ok true)
  )
)

(define-public (process-payroll (employee-id uint) (period-start uint) (period-end uint))
  (let
    (
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (company-id (get company-id employee))
      (company (unwrap! (get-company company-id) err-company-not-found))
      (payroll-id (var-get payroll-nonce))
      (payroll-count (get-employee-payroll-count employee-id))
      (base-salary (get salary employee))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    (asserts! (get is-active employee) err-not-active)
    (asserts! (get is-active company) err-not-active)
    (asserts! (< period-start period-end) err-invalid-period)
    (asserts! (<= base-salary (get treasury-balance company)) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? base-salary tx-sender (get wallet employee))))
    
    (map-set companies
      { company-id: company-id }
      (merge company {
        treasury-balance: (- (get treasury-balance company) base-salary),
        total-paid: (+ (get total-paid company) base-salary)
      })
    )
    
    (map-set employees
      { employee-id: employee-id }
      (merge employee {
        total-earned: (+ (get total-earned employee) base-salary)
      })
    )
    
    (map-set payroll-records
      { payroll-id: payroll-id }
      {
        employee-id: employee-id,
        company-id: company-id,
        amount: base-salary,
        period-start: period-start,
        period-end: period-end,
        status: "paid",
        paid-at: (var-get time-counter),
        payment-type: "regular-salary",
        notes: "Regular payroll payment"
      }
    )
    
    (map-set employee-payrolls
      { employee-id: employee-id, index: payroll-count }
      { payroll-id: payroll-id }
    )
    
    (map-set employee-payroll-count
      { employee-id: employee-id }
      { count: (+ payroll-count u1) }
    )
    
    (map-set last-payment-time
      { employee-id: employee-id }
      { timestamp: (var-get time-counter) }
    )
    
    (let
      (
        (stats (get-company-stats company-id))
      )
      (map-set company-stats
        { company-id: company-id }
        (merge stats {
          total-payroll-runs: (+ (get total-payroll-runs stats) u1)
        })
      )
    )
    
    (var-set payroll-nonce (+ payroll-id u1))
    
    (ok payroll-id)
  )
)

(define-public (request-salary-advance (company-id uint) (amount uint) (reason (string-ascii 200)))
  (let
    (
      (employee-ref (unwrap! (map-get? employee-by-wallet { wallet: tx-sender, company-id: company-id }) err-invalid-employee))
      (employee-id (get employee-id employee-ref))
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (advance-count (get-employee-advance-count employee-id))
    )
    (asserts! (get is-active employee) err-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (/ (get salary employee) u2)) err-invalid-amount)
    
    (map-set salary-advances
      { employee-id: employee-id, advance-index: advance-count }
      {
        amount: amount,
        requested-at: (var-get time-counter),
        approved-at: u0,
        status: "pending",
        reason: reason
      }
    )
    
    (map-set employee-advance-count
      { employee-id: employee-id }
      { count: (+ advance-count u1) }
    )
    
    (ok advance-count)
  )
)

(define-public (approve-salary-advance (employee-id uint) (advance-index uint))
  (let
    (
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (company-id (get company-id employee))
      (company (unwrap! (get-company company-id) err-company-not-found))
      (advance (unwrap! (get-salary-advance employee-id advance-index) err-not-found))
      (amount (get amount advance))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status advance) "pending") err-invalid-status)
    (asserts! (<= amount (get treasury-balance company)) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender (get wallet employee))))
    
    (map-set companies
      { company-id: company-id }
      (merge company {
        treasury-balance: (- (get treasury-balance company) amount),
        total-paid: (+ (get total-paid company) amount)
      })
    )
    
    (map-set salary-advances
      { employee-id: employee-id, advance-index: advance-index }
      (merge advance {
        status: "approved",
        approved-at: (var-get time-counter)
      })
    )
    
    (let
      (
        (stats (get-company-stats company-id))
      )
      (map-set company-stats
        { company-id: company-id }
        (merge stats {
          total-advances-given: (+ (get total-advances-given stats) amount)
        })
      )
    )
    
    (ok true)
  )
)

(define-public (add-deduction
                (employee-id uint)
                (amount uint)
                (reason (string-ascii 100))
                (deduction-type (string-ascii 30))
                (is-recurring bool))
  (let
    (
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (company-id (get company-id employee))
      (deduction-count (get-employee-deduction-count employee-id))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set deductions
      { employee-id: employee-id, deduction-index: deduction-count }
      {
        amount: amount,
        reason: reason,
        deduction-type: deduction-type,
        applied-at: (var-get time-counter),
        is-recurring: is-recurring
      }
    )
    
    (map-set employee-deduction-count
      { employee-id: employee-id }
      { count: (+ deduction-count u1) }
    )
    
    (let
      (
        (stats (get-company-stats company-id))
      )
      (map-set company-stats
        { company-id: company-id }
        (merge stats {
          total-deductions: (+ (get total-deductions stats) amount)
        })
      )
    )
    
    (ok deduction-count)
  )
)

(define-public (add-bonus
                (employee-id uint)
                (amount uint)
                (reason (string-ascii 100))
                (bonus-type (string-ascii 30)))
  (let
    (
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (company-id (get company-id employee))
      (bonus-count (get-employee-bonus-count employee-id))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set bonuses
      { employee-id: employee-id, bonus-index: bonus-count }
      {
        amount: amount,
        reason: reason,
        bonus-type: bonus-type,
        awarded-at: (var-get time-counter),
        paid: false
      }
    )
    
    (map-set employee-bonus-count
      { employee-id: employee-id }
      { count: (+ bonus-count u1) }
    )
    
    (ok bonus-count)
  )
)

(define-public (pay-bonus (employee-id uint) (bonus-index uint))
  (let
    (
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (company-id (get company-id employee))
      (company (unwrap! (get-company company-id) err-company-not-found))
      (bonus (unwrap! (get-bonus employee-id bonus-index) err-not-found))
      (amount (get amount bonus))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    (asserts! (not (get paid bonus)) err-already-paid)
    (asserts! (<= amount (get treasury-balance company)) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender (get wallet employee))))
    
    (map-set companies
      { company-id: company-id }
      (merge company {
        treasury-balance: (- (get treasury-balance company) amount),
        total-paid: (+ (get total-paid company) amount)
      })
    )
    
    (map-set bonuses
      { employee-id: employee-id, bonus-index: bonus-index }
      (merge bonus { paid: true })
    )
    
    (let
      (
        (stats (get-company-stats company-id))
      )
      (map-set company-stats
        { company-id: company-id }
        (merge stats {
          total-bonuses-paid: (+ (get total-bonuses-paid stats) amount)
        })
      )
    )
    
    (ok true)
  )
)

(define-public (record-attendance
                (employee-id uint)
                (period uint)
                (days-present uint)
                (days-absent uint)
                (days-leave uint))
  (let
    (
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (company-id (get company-id employee))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    
    (map-set employee-attendance
      { employee-id: employee-id, period: period }
      {
        days-present: days-present,
        days-absent: days-absent,
        days-leave: days-leave
      }
    )
    
    (ok true)
  )
)

(define-public (deactivate-employee (employee-id uint))
  (let
    (
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (company-id (get company-id employee))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    
    (map-set employees
      { employee-id: employee-id }
      (merge employee { is-active: false })
    )
    
    (ok true)
  )
)

(define-public (reactivate-employee (employee-id uint))
  (let
    (
      (employee (unwrap! (get-employee employee-id) err-invalid-employee))
      (company-id (get company-id employee))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    
    (map-set employees
      { employee-id: employee-id }
      (merge employee { is-active: true })
    )
    
    (ok true)
  )
)

(define-public (withdraw-from-treasury (company-id uint) (amount uint))
  (let
    (
      (company (unwrap! (get-company company-id) err-company-not-found))
    )
    (asserts! (is-company-owner company-id tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (get treasury-balance company)) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender (get owner company))))
    
    (map-set companies
      { company-id: company-id }
      (merge company {
        treasury-balance: (- (get treasury-balance company) amount)
      })
    )
    
    (ok true)
  )
)