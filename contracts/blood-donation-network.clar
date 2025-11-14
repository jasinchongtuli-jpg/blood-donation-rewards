;; Blood Donation Reward Network Smart Contract
;; A decentralized system for recognizing and rewarding verified blood donors

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-DONOR-NOT-FOUND (err u101))
(define-constant ERR-DONOR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-DONATION (err u103))
(define-constant ERR-BLOOD-BANK-NOT-AUTHORIZED (err u104))
(define-constant ERR-BLOOD-BANK-ALREADY-EXISTS (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-DONOR-INACTIVE (err u107))
(define-constant ERR-DONATION-NOT-FOUND (err u108))
(define-constant ERR-INVALID-BLOOD-TYPE (err u109))
(define-constant ERR-CONTRACT-ALREADY-INITIALIZED (err u110))
(define-constant ERR-CONTRACT-NOT-INITIALIZED (err u111))

;; Blood type constants for validation
(define-constant BLOOD-TYPE-A-POS u1)
(define-constant BLOOD-TYPE-A-NEG u2)
(define-constant BLOOD-TYPE-B-POS u3)
(define-constant BLOOD-TYPE-B-NEG u4)
(define-constant BLOOD-TYPE-AB-POS u5)
(define-constant BLOOD-TYPE-AB-NEG u6)
(define-constant BLOOD-TYPE-O-POS u7)
(define-constant BLOOD-TYPE-O-NEG u8)

;; Data Variables
(define-data-var contract-initialized bool false)
(define-data-var base-reward-amount uint u100)
(define-data-var rare-blood-multiplier uint u150)
(define-data-var consistency-bonus uint u50)
(define-data-var minimum-donation-volume uint u350)
(define-data-var total-donations-count uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var donation-id-nonce uint u0)

;; Data Maps

;; Donor registry with comprehensive tracking
(define-map donors
  principal
  {
    total-donations: uint,
    tokens-earned: uint,
    registration-date: uint,
    last-donation-date: uint,
    is-active: bool,
    consecutive-donations: uint,
    lifetime-volume: uint
  }
)

;; Authorized blood banks and collection facilities
(define-map blood-banks
  principal
  {
    facility-name: (string-ascii 100),
    authorized: bool,
    total-verifications: uint,
    reputation-score: uint,
    registration-date: uint
  }
)

;; Individual donation records
(define-map donations
  uint
  {
    donor: principal,
    blood-bank: principal,
    blood-type: uint,
    volume-ml: uint,
    tokens-awarded: uint,
    timestamp: uint,
    verified: bool
  }
)

;; Track donations by donor for history
(define-map donor-donation-history
  { donor: principal, donation-index: uint }
  uint
)

;; Counter for each donor's donations
(define-map donor-donation-count
  principal
  uint
)

;; Private Functions

;; Validate blood type code
(define-private (is-valid-blood-type (blood-type uint))
  (and (>= blood-type u1) (<= blood-type u8))
)

;; Check if blood type is rare (negative types)
(define-private (is-rare-blood-type (blood-type uint))
  (or (is-eq blood-type BLOOD-TYPE-A-NEG)
      (is-eq blood-type BLOOD-TYPE-B-NEG)
      (is-eq blood-type BLOOD-TYPE-AB-NEG)
      (is-eq blood-type BLOOD-TYPE-O-NEG))
)

;; Calculate reward amount based on blood type and donor history
(define-private (calculate-reward (donor principal) (blood-type uint))
  (let
    (
      (base-reward (var-get base-reward-amount))
      (donor-info (unwrap! (map-get? donors donor) u0))
      (is-rare (is-rare-blood-type blood-type))
      (consecutive (get consecutive-donations donor-info))
    )
    (let
      (
        (type-multiplied (if is-rare
          (/ (* base-reward (var-get rare-blood-multiplier)) u100)
          base-reward))
        (with-bonus (if (>= consecutive u5)
          (+ type-multiplied (var-get consistency-bonus))
          type-multiplied))
      )
      with-bonus
    )
  )
)

;; Update donor statistics after donation
(define-private (update-donor-stats (donor principal) (volume uint) (tokens uint))
  (let
    (
      (current-info (unwrap! (map-get? donors donor) (err false)))
      (new-total (+ (get total-donations current-info) u1))
      (new-tokens (+ (get tokens-earned current-info) tokens))
      (new-volume (+ (get lifetime-volume current-info) volume))
      (new-consecutive (+ (get consecutive-donations current-info) u1))
    )
    (ok (map-set donors donor
      (merge current-info {
        total-donations: new-total,
        tokens-earned: new-tokens,
        last-donation-date: stacks-block-height,
        consecutive-donations: new-consecutive,
        lifetime-volume: new-volume
      })
    ))
  )
)

;; Update blood bank statistics
(define-private (update-blood-bank-stats (blood-bank principal))
  (let
    (
      (bank-info (unwrap! (map-get? blood-banks blood-bank) (err false)))
      (new-verifications (+ (get total-verifications bank-info) u1))
      (new-reputation (+ (get reputation-score bank-info) u1))
    )
    (ok (map-set blood-banks blood-bank
      (merge bank-info {
        total-verifications: new-verifications,
        reputation-score: new-reputation
      })
    ))
  )
)

;; Public Functions

;; Initialize contract with default parameters
(define-public (initialize-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (var-get contract-initialized)) ERR-CONTRACT-ALREADY-INITIALIZED)
    (var-set contract-initialized true)
    (ok true)
  )
)

;; Register a new donor in the system
(define-public (register-donor)
  (let
    (
      (donor tx-sender)
    )
    (asserts! (var-get contract-initialized) ERR-CONTRACT-NOT-INITIALIZED)
    (asserts! (is-none (map-get? donors donor)) ERR-DONOR-ALREADY-EXISTS)
    (ok (map-set donors donor {
      total-donations: u0,
      tokens-earned: u0,
      registration-date: stacks-block-height,
      last-donation-date: u0,
      is-active: true,
      consecutive-donations: u0,
      lifetime-volume: u0
    }))
  )
)

;; Add authorized blood bank (admin only)
(define-public (add-blood-bank (bank principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (var-get contract-initialized) ERR-CONTRACT-NOT-INITIALIZED)
    (asserts! (is-none (map-get? blood-banks bank)) ERR-BLOOD-BANK-ALREADY-EXISTS)
    (ok (map-set blood-banks bank {
      facility-name: name,
      authorized: true,
      total-verifications: u0,
      reputation-score: u100,
      registration-date: stacks-block-height
    }))
  )
)

;; Remove blood bank authorization (admin only)
(define-public (remove-blood-bank (bank principal))
  (let
    (
      (bank-info (unwrap! (map-get? blood-banks bank) ERR-BLOOD-BANK-NOT-AUTHORIZED))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (var-get contract-initialized) ERR-CONTRACT-NOT-INITIALIZED)
    (ok (map-set blood-banks bank
      (merge bank-info { authorized: false })
    ))
  )
)

;; Record a verified blood donation
(define-public (record-donation (donor principal) (blood-type uint) (volume uint))
  (let
    (
      (blood-bank tx-sender)
      (bank-info (unwrap! (map-get? blood-banks blood-bank) ERR-BLOOD-BANK-NOT-AUTHORIZED))
      (donor-info (unwrap! (map-get? donors donor) ERR-DONOR-NOT-FOUND))
      (donation-id (var-get donation-id-nonce))
      (tokens-to-award (calculate-reward donor blood-type))
      (current-donor-count (default-to u0 (map-get? donor-donation-count donor)))
    )
    (asserts! (var-get contract-initialized) ERR-CONTRACT-NOT-INITIALIZED)
    (asserts! (get authorized bank-info) ERR-BLOOD-BANK-NOT-AUTHORIZED)
    (asserts! (get is-active donor-info) ERR-DONOR-INACTIVE)
    (asserts! (is-valid-blood-type blood-type) ERR-INVALID-BLOOD-TYPE)
    (asserts! (>= volume (var-get minimum-donation-volume)) ERR-INVALID-AMOUNT)
    
    ;; Store donation record
    (map-set donations donation-id {
      donor: donor,
      blood-bank: blood-bank,
      blood-type: blood-type,
      volume-ml: volume,
      tokens-awarded: tokens-to-award,
      timestamp: stacks-block-height,
      verified: true
    })
    
    ;; Update donor history tracking
    (map-set donor-donation-history
      { donor: donor, donation-index: current-donor-count }
      donation-id
    )
    (map-set donor-donation-count donor (+ current-donor-count u1))
    
    ;; Update statistics
    (unwrap! (update-donor-stats donor volume tokens-to-award) ERR-INVALID-DONATION)
    (unwrap! (update-blood-bank-stats blood-bank) ERR-INVALID-DONATION)
    
    ;; Update global counters
    (var-set donation-id-nonce (+ donation-id u1))
    (var-set total-donations-count (+ (var-get total-donations-count) u1))
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) tokens-to-award))
    
    (ok donation-id)
  )
)

;; Update donor active status (admin only)
(define-public (update-donor-status (donor principal) (active bool))
  (let
    (
      (donor-info (unwrap! (map-get? donors donor) ERR-DONOR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (var-get contract-initialized) ERR-CONTRACT-NOT-INITIALIZED)
    (ok (map-set donors donor
      (merge donor-info { is-active: active })
    ))
  )
)

;; Update base reward amount (admin only)
(define-public (update-reward-rate (new-amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (var-get contract-initialized) ERR-CONTRACT-NOT-INITIALIZED)
    (asserts! (> new-amount u0) ERR-INVALID-AMOUNT)
    (var-set base-reward-amount new-amount)
    (ok true)
  )
)

;; Update rare blood type multiplier (admin only)
(define-public (update-rare-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (var-get contract-initialized) ERR-CONTRACT-NOT-INITIALIZED)
    (asserts! (>= new-multiplier u100) ERR-INVALID-AMOUNT)
    (var-set rare-blood-multiplier new-multiplier)
    (ok true)
  )
)

;; Update consistency bonus (admin only)
(define-public (update-consistency-bonus (new-bonus uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (var-get contract-initialized) ERR-CONTRACT-NOT-INITIALIZED)
    (var-set consistency-bonus new-bonus)
    (ok true)
  )
)

;; Read-only Functions

;; Get donor information
(define-read-only (get-donor-info (donor principal))
  (ok (unwrap! (map-get? donors donor) ERR-DONOR-NOT-FOUND))
)

;; Get blood bank information
(define-read-only (get-blood-bank-info (bank principal))
  (ok (unwrap! (map-get? blood-banks bank) ERR-BLOOD-BANK-NOT-AUTHORIZED))
)

;; Get donation details by ID
(define-read-only (get-donation-details (donation-id uint))
  (ok (unwrap! (map-get? donations donation-id) ERR-DONATION-NOT-FOUND))
)

;; Get donor's donation history entry
(define-read-only (get-donor-donation (donor principal) (index uint))
  (ok (unwrap! (map-get? donor-donation-history { donor: donor, donation-index: index }) ERR-DONATION-NOT-FOUND))
)

;; Get total donation count for a donor
(define-read-only (get-donor-donation-count (donor principal))
  (ok (default-to u0 (map-get? donor-donation-count donor)))
)

;; Get total system donations
(define-read-only (get-total-donations)
  (ok (var-get total-donations-count))
)

;; Get total tokens distributed
(define-read-only (get-total-tokens-distributed)
  (ok (var-get total-tokens-distributed))
)

;; Get current base reward
(define-read-only (get-base-reward)
  (ok (var-get base-reward-amount))
)

;; Get rare blood multiplier
(define-read-only (get-rare-multiplier)
  (ok (var-get rare-blood-multiplier))
)

;; Get consistency bonus
(define-read-only (get-consistency-bonus)
  (ok (var-get consistency-bonus))
)

;; Get minimum donation volume
(define-read-only (get-minimum-volume)
  (ok (var-get minimum-donation-volume))
)

;; Check if contract is initialized
(define-read-only (is-contract-initialized)
  (ok (var-get contract-initialized))
)

;; Calculate donor reputation score
(define-read-only (calculate-donor-reputation (donor principal))
  (let
    (
      (donor-info (unwrap! (map-get? donors donor) ERR-DONOR-NOT-FOUND))
      (total-donations (get total-donations donor-info))
      (consecutive (get consecutive-donations donor-info))
      (volume (get lifetime-volume donor-info))
    )
    (ok (+ (* total-donations u10) (* consecutive u5) (/ volume u1000)))
  )
)

;; Check if donor is eligible for bonus
(define-read-only (is-eligible-for-bonus (donor principal))
  (let
    (
      (donor-info (unwrap! (map-get? donors donor) ERR-DONOR-NOT-FOUND))
    )
    (ok (>= (get consecutive-donations donor-info) u5))
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

;; Verify blood bank authorization status
(define-read-only (is-blood-bank-authorized (bank principal))
  (match (map-get? blood-banks bank)
    bank-info (ok (get authorized bank-info))
    (ok false)
  )
)

;; Check if donor exists and is active
(define-read-only (is-donor-active (donor principal))
  (match (map-get? donors donor)
    donor-info (ok (get is-active donor-info))
    (ok false)
  )
)

;; title: blood-donation-network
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

