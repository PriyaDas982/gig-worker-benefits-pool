;; contribution-collector
;; Collects and manages benefit contributions from gig workers and platforms

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-percentage (err u105))

;; Data Variables
(define-data-var total-contributions uint u0)
(define-data-var total-workers uint u0)
(define-data-var base-contribution-rate uint u250) ;; 2.5% in basis points
(define-data-var platform-match-rate uint u200) ;; 2.0% in basis points

;; Data Maps
(define-map worker-accounts
  principal
  {
    total-contributed: uint,
    total-earned: uint,
    total-hours: uint,
    retirement-balance: uint,
    contribution-tier: uint,
    last-contribution: uint,
    platforms-count: uint,
    is-active: bool
  }
)

(define-map platform-accounts
  principal
  {
    total-matched: uint,
    worker-count: uint,
    total-hours-facilitated: uint,
    match-rate: uint,
    is-verified: bool
  }
)

(define-map worker-platform-activity
  { worker: principal, platform: principal }
  {
    earnings: uint,
    hours: uint,
    contributions: uint,
    last-activity: uint
  }
)

(define-map annual-statements
  { worker: principal, year: uint }
  {
    total-contributions: uint,
    platform-matches: uint,
    retirement-deposits: uint,
    hours-worked: uint,
    average-hourly-rate: uint
  }
)

;; Public Functions

;; Register a new worker account
(define-public (register-worker)
  (let ((worker tx-sender))
    (asserts! (is-none (map-get? worker-accounts worker)) err-already-exists)
    (map-set worker-accounts worker {
      total-contributed: u0,
      total-earned: u0,
      total-hours: u0,
      retirement-balance: u0,
      contribution-tier: u1,
      last-contribution: stacks-block-height,
      platforms-count: u0,
      is-active: true
    })
    (var-set total-workers (+ (var-get total-workers) u1))
    (ok true)
  )
)

;; Register a platform
(define-public (register-platform (match-rate uint))
  (let ((platform tx-sender))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= match-rate u500) err-invalid-percentage)
    (map-set platform-accounts platform {
      total-matched: u0,
      worker-count: u0,
      total-hours-facilitated: u0,
      match-rate: match-rate,
      is-verified: true
    })
    (ok true)
  )
)

;; Record worker earnings and collect contributions
(define-public (record-earnings (worker principal) (platform principal) (amount uint) (hours uint))
  (let (
    (worker-data (unwrap! (map-get? worker-accounts worker) err-not-found))
    (platform-data (unwrap! (map-get? platform-accounts platform) err-not-found))
    (contribution-rate (calculate-contribution-rate (get contribution-tier worker-data)))
    (worker-contribution (/ (* amount contribution-rate) u10000))
    (platform-match (/ (* amount (get match-rate platform-data)) u10000))
    (retirement-portion (/ worker-contribution u2))
    (activity-key { worker: worker, platform: platform })
    (existing-activity (default-to 
      { earnings: u0, hours: u0, contributions: u0, last-activity: u0 }
      (map-get? worker-platform-activity activity-key)
    ))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> hours u0) err-invalid-amount)
    
    ;; Update worker account
    (map-set worker-accounts worker (merge worker-data {
      total-contributed: (+ (get total-contributed worker-data) worker-contribution),
      total-earned: (+ (get total-earned worker-data) amount),
      total-hours: (+ (get total-hours worker-data) hours),
      retirement-balance: (+ (get retirement-balance worker-data) retirement-portion),
      last-contribution: stacks-block-height
    }))
    
    ;; Update platform account
    (map-set platform-accounts platform (merge platform-data {
      total-matched: (+ (get total-matched platform-data) platform-match),
      total-hours-facilitated: (+ (get total-hours-facilitated platform-data) hours)
    }))
    
    ;; Update worker-platform activity
    (map-set worker-platform-activity activity-key {
      earnings: (+ (get earnings existing-activity) amount),
      hours: (+ (get hours existing-activity) hours),
      contributions: (+ (get contributions existing-activity) worker-contribution),
      last-activity: stacks-block-height
    })
    
    ;; Update total contributions
    (var-set total-contributions (+ (var-get total-contributions) worker-contribution platform-match))
    
    (ok { 
      worker-contribution: worker-contribution,
      platform-match: platform-match,
      retirement-deposit: retirement-portion
    })
  )
)

;; Update worker contribution tier based on earnings
(define-public (update-contribution-tier (worker principal))
  (let (
    (worker-data (unwrap! (map-get? worker-accounts worker) err-not-found))
    (total-earned (get total-earned worker-data))
    (new-tier (calculate-tier total-earned))
  )
    (map-set worker-accounts worker (merge worker-data {
      contribution-tier: new-tier
    }))
    (ok new-tier)
  )
)

;; Generate annual statement
(define-public (generate-annual-statement (worker principal) (year uint))
  (let (
    (worker-data (unwrap! (map-get? worker-accounts worker) err-not-found))
  )
    (map-set annual-statements { worker: worker, year: year } {
      total-contributions: (get total-contributed worker-data),
      platform-matches: u0,
      retirement-deposits: (get retirement-balance worker-data),
      hours-worked: (get total-hours worker-data),
      average-hourly-rate: (if (> (get total-hours worker-data) u0)
        (/ (get total-earned worker-data) (get total-hours worker-data))
        u0
      )
    })
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-worker-account (worker principal))
  (ok (map-get? worker-accounts worker))
)

(define-read-only (get-platform-account (platform principal))
  (ok (map-get? platform-accounts platform))
)

(define-read-only (get-worker-platform-activity (worker principal) (platform principal))
  (ok (map-get? worker-platform-activity { worker: worker, platform: platform }))
)

(define-read-only (get-annual-statement (worker principal) (year uint))
  (ok (map-get? annual-statements { worker: worker, year: year }))
)

(define-read-only (get-total-contributions)
  (ok (var-get total-contributions))
)

(define-read-only (get-total-workers)
  (ok (var-get total-workers))
)

(define-read-only (calculate-contribution-rate (tier uint))
  (if (is-eq tier u1)
    u200  ;; 2.0% for tier 1
    (if (is-eq tier u2)
      u250  ;; 2.5% for tier 2
      (if (is-eq tier u3)
        u300  ;; 3.0% for tier 3
        u350  ;; 3.5% for tier 4+
      )
    )
  )
)

;; Private functions

(define-private (calculate-tier (total-earned uint))
  (if (< total-earned u50000000000)  ;; < 50k STX
    u1
    (if (< total-earned u100000000000)  ;; < 100k STX
      u2
      (if (< total-earned u250000000000)  ;; < 250k STX
        u3
        u4
      )
    )
  )
)

;; title: contribution-collector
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

