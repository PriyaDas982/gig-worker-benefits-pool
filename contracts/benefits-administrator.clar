;; benefits-administrator
;; Administers health insurance, retirement, paid leave, and other benefits for gig workers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-claimed (err u202))
(define-constant err-insufficient-hours (err u203))
(define-constant err-insufficient-funds (err u204))
(define-constant err-invalid-amount (err u205))
(define-constant err-not-eligible (err u206))

;; Data Variables
(define-data-var total-benefits-paid uint u0)
(define-data-var health-insurance-pool uint u0)
(define-data-var emergency-fund-pool uint u0)
(define-data-var training-fund-pool uint u0)
(define-data-var min-hours-for-benefits uint u520) ;; ~10 hours/week for a year

;; Data Maps
(define-map worker-benefits
  principal
  {
    health-plan-tier: uint,
    retirement-portfolio: uint,
    paid-leave-balance: uint,
    sick-days-used: uint,
    vacation-days-used: uint,
    parental-leave-used: uint,
    emergency-grants-received: uint,
    training-grants-received: uint,
    total-benefits-claimed: uint,
    enrollment-date: uint,
    last-benefit-claim: uint
  }
)

(define-map health-insurance-plans
  uint
  {
    name: (string-ascii 50),
    monthly-premium: uint,
    annual-deductible: uint,
    coverage-percentage: uint,
    min-hours-required: uint
  }
)

(define-map retirement-portfolios
  uint
  {
    name: (string-ascii 50),
    risk-level: uint,
    expected-return: uint,
    management-fee: uint
  }
)

(define-map paid-leave-claims
  { worker: principal, claim-id: uint }
  {
    leave-type: uint,
    days-requested: uint,
    days-approved: uint,
    start-date: uint,
    status: uint,
    claim-date: uint
  }
)

(define-map emergency-assistance-requests
  { worker: principal, request-id: uint }
  {
    amount-requested: uint,
    amount-approved: uint,
    reason: (string-ascii 200),
    status: uint,
    request-date: uint,
    approval-date: uint
  }
)

(define-map training-grants
  { worker: principal, grant-id: uint }
  {
    program-name: (string-ascii 100),
    amount: uint,
    duration-weeks: uint,
    status: uint,
    start-date: uint
  }
)

(define-map worker-claim-counters
  principal
  uint
)

;; Public Functions

;; Enroll worker in benefits system
(define-public (enroll-worker (health-tier uint) (retirement-portfolio uint))
  (let ((worker tx-sender))
    (asserts! (is-none (map-get? worker-benefits worker)) err-already-claimed)
    (map-set worker-benefits worker {
      health-plan-tier: health-tier,
      retirement-portfolio: retirement-portfolio,
      paid-leave-balance: u0,
      sick-days-used: u0,
      vacation-days-used: u0,
      parental-leave-used: u0,
      emergency-grants-received: u0,
      training-grants-received: u0,
      total-benefits-claimed: u0,
      enrollment-date: stacks-block-height,
      last-benefit-claim: u0
    })
    (map-set worker-claim-counters worker u0)
    (ok true)
  )
)

;; Update worker health insurance plan
(define-public (update-health-plan (new-tier uint))
  (let (
    (worker tx-sender)
    (benefits (unwrap! (map-get? worker-benefits worker) err-not-found))
  )
    (map-set worker-benefits worker (merge benefits {
      health-plan-tier: new-tier
    }))
    (ok true)
  )
)

;; Update retirement portfolio allocation
(define-public (update-retirement-portfolio (new-portfolio uint))
  (let (
    (worker tx-sender)
    (benefits (unwrap! (map-get? worker-benefits worker) err-not-found))
  )
    (map-set worker-benefits worker (merge benefits {
      retirement-portfolio: new-portfolio
    }))
    (ok true)
  )
)

;; Request paid leave
(define-public (request-paid-leave (leave-type uint) (days uint))
  (let (
    (worker tx-sender)
    (benefits (unwrap! (map-get? worker-benefits worker) err-not-found))
    (claim-id (+ (default-to u0 (map-get? worker-claim-counters worker)) u1))
    (available-days (get paid-leave-balance benefits))
  )
    (asserts! (>= available-days days) err-insufficient-hours)
    
    (map-set paid-leave-claims { worker: worker, claim-id: claim-id } {
      leave-type: leave-type,
      days-requested: days,
      days-approved: days,
      start-date: stacks-block-height,
      status: u1,
      claim-date: stacks-block-height
    })
    
    (map-set worker-benefits worker (merge benefits {
      paid-leave-balance: (- available-days days),
      last-benefit-claim: stacks-block-height
    }))
    
    (map-set worker-claim-counters worker claim-id)
    (var-set total-benefits-paid (+ (var-get total-benefits-paid) (* days u100)))
    
    (ok claim-id)
  )
)

;; Apply for emergency assistance
(define-public (apply-emergency-assistance (amount uint) (reason (string-ascii 200)))
  (let (
    (worker tx-sender)
    (benefits (unwrap! (map-get? worker-benefits worker) err-not-found))
    (request-id (+ (default-to u0 (map-get? worker-claim-counters worker)) u1))
    (available-funds (var-get emergency-fund-pool))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= available-funds amount) err-insufficient-funds)
    
    (map-set emergency-assistance-requests { worker: worker, request-id: request-id } {
      amount-requested: amount,
      amount-approved: u0,
      reason: reason,
      status: u0,
      request-date: stacks-block-height,
      approval-date: u0
    })
    
    (map-set worker-claim-counters worker request-id)
    (ok request-id)
  )
)

;; Approve emergency assistance (owner only)
(define-public (approve-emergency-assistance (worker principal) (request-id uint) (approved-amount uint))
  (let (
    (request (unwrap! (map-get? emergency-assistance-requests { worker: worker, request-id: request-id }) err-not-found))
    (benefits (unwrap! (map-get? worker-benefits worker) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= (var-get emergency-fund-pool) approved-amount) err-insufficient-funds)
    
    (map-set emergency-assistance-requests { worker: worker, request-id: request-id } (merge request {
      amount-approved: approved-amount,
      status: u1,
      approval-date: stacks-block-height
    }))
    
    (map-set worker-benefits worker (merge benefits {
      emergency-grants-received: (+ (get emergency-grants-received benefits) approved-amount),
      total-benefits-claimed: (+ (get total-benefits-claimed benefits) approved-amount),
      last-benefit-claim: stacks-block-height
    }))
    
    (var-set emergency-fund-pool (- (var-get emergency-fund-pool) approved-amount))
    (var-set total-benefits-paid (+ (var-get total-benefits-paid) approved-amount))
    
    (ok true)
  )
)

;; Apply for training grant
(define-public (apply-training-grant (program-name (string-ascii 100)) (amount uint) (duration-weeks uint))
  (let (
    (worker tx-sender)
    (benefits (unwrap! (map-get? worker-benefits worker) err-not-found))
    (grant-id (+ (default-to u0 (map-get? worker-claim-counters worker)) u1))
    (available-funds (var-get training-fund-pool))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= available-funds amount) err-insufficient-funds)
    
    (map-set training-grants { worker: worker, grant-id: grant-id } {
      program-name: program-name,
      amount: amount,
      duration-weeks: duration-weeks,
      status: u0,
      start-date: u0
    })
    
    (map-set worker-claim-counters worker grant-id)
    (ok grant-id)
  )
)

;; Approve training grant (owner only)
(define-public (approve-training-grant (worker principal) (grant-id uint))
  (let (
    (grant (unwrap! (map-get? training-grants { worker: worker, grant-id: grant-id }) err-not-found))
    (benefits (unwrap! (map-get? worker-benefits worker) err-not-found))
    (grant-amount (get amount grant))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= (var-get training-fund-pool) grant-amount) err-insufficient-funds)
    
    (map-set training-grants { worker: worker, grant-id: grant-id } (merge grant {
      status: u1,
      start-date: stacks-block-height
    }))
    
    (map-set worker-benefits worker (merge benefits {
      training-grants-received: (+ (get training-grants-received benefits) grant-amount),
      total-benefits-claimed: (+ (get total-benefits-claimed benefits) grant-amount),
      last-benefit-claim: stacks-block-height
    }))
    
    (var-set training-fund-pool (- (var-get training-fund-pool) grant-amount))
    (var-set total-benefits-paid (+ (var-get total-benefits-paid) grant-amount))
    
    (ok true)
  )
)

;; Add funds to benefit pools (owner only)
(define-public (fund-benefit-pool (pool-type uint) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    
    (if (is-eq pool-type u1)
      (var-set health-insurance-pool (+ (var-get health-insurance-pool) amount))
      (if (is-eq pool-type u2)
        (var-set emergency-fund-pool (+ (var-get emergency-fund-pool) amount))
        (var-set training-fund-pool (+ (var-get training-fund-pool) amount))
      )
    )
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-worker-benefits (worker principal))
  (ok (map-get? worker-benefits worker))
)

(define-read-only (get-paid-leave-claim (worker principal) (claim-id uint))
  (ok (map-get? paid-leave-claims { worker: worker, claim-id: claim-id }))
)

(define-read-only (get-emergency-request (worker principal) (request-id uint))
  (ok (map-get? emergency-assistance-requests { worker: worker, request-id: request-id }))
)

(define-read-only (get-training-grant (worker principal) (grant-id uint))
  (ok (map-get? training-grants { worker: worker, grant-id: grant-id }))
)

(define-read-only (get-total-benefits-paid)
  (ok (var-get total-benefits-paid))
)

(define-read-only (get-pool-balance (pool-type uint))
  (ok (if (is-eq pool-type u1)
    (var-get health-insurance-pool)
    (if (is-eq pool-type u2)
      (var-get emergency-fund-pool)
      (var-get training-fund-pool)
    )
  ))
)

;; title: benefits-administrator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

