;; CityBond - Tokenized Bonds for Local Projects
;; This contract enables cities to issue tokenized bonds for infrastructure projects

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-INVALID-BOND-PARAMS (err u100))
(define-constant ERR-INSUFFICIENT-FUNDS (err u101))
(define-constant ERR-BOND-NOT-FOUND (err u102))
(define-constant ERR-UNAUTHORIZED (err u103))
(define-constant ERR-BOND-MATURED (err u104))
(define-constant ERR-INVALID-INTEREST (err u105))
(define-constant ERR-BOND-NOT-ACTIVE (err u106))
(define-constant ERR-ALREADY-CLAIMED (err u107))
(define-constant ERR-NOT-MATURED (err u108))

;; Data Variables
(define-data-var bond-counter uint u0)
(define-data-var total-bonds-issued uint u0)
(define-data-var total-interest-paid uint u0)

;; Bond Structure
(define-map bonds
  uint ;; bond-id
  {
    issuer: principal,
    total-amount: uint,
    interest-rate: uint, ;; percentage * 100 (e.g., 500 = 5%)
    maturity-date: uint, ;; block height
    project-description: (string-ascii 256),
    issue-date: uint,
    is-active: bool,
    tokens-sold: uint,
    principal-repaid: bool,
    last-interest-payment: uint
  }
)

;; Bond Token Balances
(define-map bond-balances
  { bond-id: uint, holder: principal }
  uint ;; amount of bond tokens
)

;; Total Bond Tokens per Bond
(define-map total-bond-tokens
  uint ;; bond-id
  uint ;; total tokens issued
)

;; Interest Claims Tracking
(define-map interest-claims
  { bond-id: uint, holder: principal, payment-period: uint }
  bool ;; claimed status
)

;; Bond Issuance Events
(define-map bond-issuers
  principal
  (list 50 uint) ;; list of bond IDs issued by this principal
)

;; Bond Trading History
(define-map trade-history
  uint ;; trade-id
  {
    bond-id: uint,
    seller: principal,
    buyer: principal,
    amount: uint,
    price-per-token: uint,
    trade-block: uint
  }
)

(define-data-var trade-counter uint u0)

;; Public Functions

;; Issue a new municipal bond
(define-public (issue-bond 
  (total-amount uint)
  (interest-rate uint)
  (maturity-blocks uint)
  (project-description (string-ascii 256))
  )
  (let 
    (
      (bond-id (+ (var-get bond-counter) u1))
      (maturity-date (+ stacks-block-height maturity-blocks))
      (current-issuer-bonds (default-to (list) (map-get? bond-issuers tx-sender)))
    )
    ;; Validate parameters
    (asserts! (and (> total-amount u0) (> interest-rate u0) (> maturity-blocks u0)) ERR-INVALID-BOND-PARAMS)
    (asserts! (< interest-rate u10000) ERR-INVALID-BOND-PARAMS) ;; Max 100% interest rate
    (asserts! (> maturity-blocks u1000) ERR-INVALID-BOND-PARAMS) ;; Min 1000 blocks (~1 week)
    
    ;; Create the bond
    (map-set bonds bond-id
      {
        issuer: tx-sender,
        total-amount: total-amount,
        interest-rate: interest-rate,
        maturity-date: maturity-date,
        project-description: project-description,
        issue-date: stacks-block-height,
        is-active: true,
        tokens-sold: u0,
        principal-repaid: false,
        last-interest-payment: stacks-block-height
      }
    )
    
    ;; Initialize total tokens for this bond
    (map-set total-bond-tokens bond-id total-amount)
    
    ;; Update issuer's bond list
    (map-set bond-issuers tx-sender (unwrap! (as-max-len? (append current-issuer-bonds bond-id) u50) ERR-INVALID-BOND-PARAMS))
    
    ;; Update counters
    (var-set bond-counter bond-id)
    (var-set total-bonds-issued (+ (var-get total-bonds-issued) u1))
    
    (ok bond-id)
  )
)

;; Purchase bond tokens
(define-public (purchase-bond (bond-id uint) (amount uint))
  (let 
    (
      (bond (unwrap! (map-get? bonds bond-id) ERR-BOND-NOT-FOUND))
      (current-balance (default-to u0 (map-get? bond-balances { bond-id: bond-id, holder: tx-sender })))
      (available-tokens (- (get total-amount bond) (get tokens-sold bond)))
    )
    ;; Validate purchase
    (asserts! (get is-active bond) ERR-BOND-NOT-ACTIVE)
    (asserts! (> amount u0) ERR-INVALID-BOND-PARAMS)
    (asserts! (>= available-tokens amount) ERR-INSUFFICIENT-FUNDS)
    (asserts! (<= stacks-block-height (get maturity-date bond)) ERR-BOND-MATURED)
    
    ;; Update bond balance for buyer
    (map-set bond-balances 
      { bond-id: bond-id, holder: tx-sender } 
      (+ current-balance amount)
    )
    
    ;; Update total tokens sold
    (map-set bonds bond-id
      (merge bond { tokens-sold: (+ (get tokens-sold bond) amount) })
    )
    
    (ok amount)
  )
)

;; Transfer bond tokens between users
(define-public (transfer-bond (bond-id uint) (amount uint) (recipient principal))
  (let 
    (
      (sender-balance (default-to u0 (map-get? bond-balances { bond-id: bond-id, holder: tx-sender })))
      (recipient-balance (default-to u0 (map-get? bond-balances { bond-id: bond-id, holder: recipient })))
      (trade-id (+ (var-get trade-counter) u1))
    )
    ;; Validate transfer
    (asserts! (> amount u0) ERR-INVALID-BOND-PARAMS)
    (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-FUNDS)
    (asserts! (not (is-eq tx-sender recipient)) ERR-INVALID-BOND-PARAMS)
    
    ;; Update balances
    (map-set bond-balances 
      { bond-id: bond-id, holder: tx-sender } 
      (- sender-balance amount)
    )
    
    (map-set bond-balances 
      { bond-id: bond-id, holder: recipient } 
      (+ recipient-balance amount)
    )
    
    ;; Record trade
    (map-set trade-history trade-id
      {
        bond-id: bond-id,
        seller: tx-sender,
        buyer: recipient,
        amount: amount,
        price-per-token: u1000000, ;; 1 STX per token (microSTX)
        trade-block: stacks-block-height
      }
    )
    
    (var-set trade-counter trade-id)
    
    (ok trade-id)
  )
)

;; Claim interest payment
(define-public (claim-interest (bond-id uint) (payment-period uint))
  (let 
    (
      (bond (unwrap! (map-get? bonds bond-id) ERR-BOND-NOT-FOUND))
      (holder-balance (default-to u0 (map-get? bond-balances { bond-id: bond-id, holder: tx-sender })))
      (already-claimed (default-to false (map-get? interest-claims { bond-id: bond-id, holder: tx-sender, payment-period: payment-period })))
      (interest-amount (/ (* holder-balance (get interest-rate bond)) u10000))
    )
    ;; Validate claim
    (asserts! (> holder-balance u0) ERR-INSUFFICIENT-FUNDS)
    (asserts! (not already-claimed) ERR-ALREADY-CLAIMED)
    (asserts! (get is-active bond) ERR-BOND-NOT-ACTIVE)
    
    ;; Mark as claimed
    (map-set interest-claims 
      { bond-id: bond-id, holder: tx-sender, payment-period: payment-period } 
      true
    )
    
    ;; Update total interest paid
    (var-set total-interest-paid (+ (var-get total-interest-paid) interest-amount))
    
    (ok interest-amount)
  )
)

;; Repay principal at bond maturity
(define-public (repay-principal (bond-id uint))
  (let 
    (
      (bond (unwrap! (map-get? bonds bond-id) ERR-BOND-NOT-FOUND))
      (holder-balance (default-to u0 (map-get? bond-balances { bond-id: bond-id, holder: tx-sender })))
    )
    ;; Validate repayment conditions
    (asserts! (> holder-balance u0) ERR-INSUFFICIENT-FUNDS)
    (asserts! (>= stacks-block-height (get maturity-date bond)) ERR-NOT-MATURED)
    (asserts! (not (get principal-repaid bond)) ERR-ALREADY-CLAIMED)
    
    ;; Clear holder's balance (they receive principal)
    (map-set bond-balances 
      { bond-id: bond-id, holder: tx-sender } 
      u0
    )
    
    ;; Mark principal as repaid if this was the last holder
    (if (is-eq (get tokens-sold bond) holder-balance)
      (map-set bonds bond-id (merge bond { principal-repaid: true }))
      true
    )
    
    (ok holder-balance)
  )
)

;; Deactivate a bond (only issuer)
(define-public (deactivate-bond (bond-id uint))
  (let 
    (
      (bond (unwrap! (map-get? bonds bond-id) ERR-BOND-NOT-FOUND))
    )
    ;; Only issuer can deactivate
    (asserts! (is-eq tx-sender (get issuer bond)) ERR-UNAUTHORIZED)
    
    ;; Update bond status
    (map-set bonds bond-id (merge bond { is-active: false }))
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get bond details
(define-read-only (get-bond-details (bond-id uint))
  (map-get? bonds bond-id)
)

;; Get bond balance for a holder
(define-read-only (get-bond-balance (bond-id uint) (holder principal))
  (default-to u0 (map-get? bond-balances { bond-id: bond-id, holder: holder }))
)

;; Get total bonds issued
(define-read-only (get-total-bonds)
  (var-get total-bonds-issued)
)

;; Calculate current interest for a holder
(define-read-only (calculate-interest (bond-id uint) (holder principal))
  (let 
    (
      (bond (unwrap! (map-get? bonds bond-id) ERR-BOND-NOT-FOUND))
      (holder-balance (default-to u0 (map-get? bond-balances { bond-id: bond-id, holder: holder })))
    )
    (ok (/ (* holder-balance (get interest-rate bond)) u10000))
  )
)

;; Get available tokens for a bond
(define-read-only (get-available-tokens (bond-id uint))
  (let 
    (
      (bond (unwrap! (map-get? bonds bond-id) ERR-BOND-NOT-FOUND))
    )
    (ok (- (get total-amount bond) (get tokens-sold bond)))
  )
)

;; Get bonds issued by an address
(define-read-only (get-issuer-bonds (issuer principal))
  (default-to (list) (map-get? bond-issuers issuer))
)

;; Check if bond is matured
(define-read-only (is-bond-matured (bond-id uint))
  (let 
    (
      (bond (unwrap! (map-get? bonds bond-id) ERR-BOND-NOT-FOUND))
    )
    (ok (>= stacks-block-height (get maturity-date bond)))
  )
)

;; Get trade details
(define-read-only (get-trade-details (trade-id uint))
  (map-get? trade-history trade-id)
)

;; Get total interest paid
(define-read-only (get-total-interest-paid)
  (var-get total-interest-paid)
)

;; Get current bond counter
(define-read-only (get-bond-counter)
  (var-get bond-counter)
)

;; Check if interest has been claimed
(define-read-only (has-claimed-interest (bond-id uint) (holder principal) (payment-period uint))
  (default-to false (map-get? interest-claims { bond-id: bond-id, holder: holder, payment-period: payment-period }))
)

;; title: city-bond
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

