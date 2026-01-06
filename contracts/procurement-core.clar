;; Procurement Verification System
;; A transparent procurement platform connecting buyers and suppliers
;; with built-in verification, escrow, and reputation management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-deadline-passed (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-not-verified (err u108))
(define-constant err-already-verified (err u109))
(define-constant err-invalid-bid (err u110))
(define-constant err-cannot-cancel (err u111))

;; Supplier registration deposit
(define-constant supplier-deposit u1000000)

;; Data Variables
(define-data-var next-supplier-id uint u1)
(define-data-var next-request-id uint u1)
(define-data-var next-bid-id uint u1)
(define-data-var next-contract-id uint u1)
(define-data-var next-delivery-id uint u1)
(define-data-var next-dispute-id uint u1)
(define-data-var platform-fee-percentage uint u2)

;; Supplier Data Structure
(define-map suppliers
  uint
  {
    owner: principal,
    business-name: (string-ascii 100),
    registration-block: uint,
    verified: bool,
    reputation-score: uint,
    completed-contracts: uint,
    total-value-delivered: uint,
    deposit-amount: uint,
    active: bool
  }
)

(define-map supplier-lookup principal uint)

;; Procurement Request Data Structure
(define-map procurement-requests
  uint
  {
    buyer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    budget: uint,
    deadline: uint,
    created-at: uint,
    status: (string-ascii 20),
    winning-bid-id: (optional uint),
    escrow-amount: uint,
    category: (string-ascii 50)
  }
)

;; Bid Data Structure
(define-map bids
  uint
  {
    request-id: uint,
    supplier-id: uint,
    supplier-principal: principal,
    bid-amount: uint,
    delivery-timeline: uint,
    proposal: (string-ascii 500),
    submitted-at: uint,
    status: (string-ascii 20)
  }
)

(define-map request-bids uint (list 50 uint))

;; Contract Data Structure
(define-map procurement-contracts
  uint
  {
    request-id: uint,
    bid-id: uint,
    buyer: principal,
    supplier: principal,
    contract-amount: uint,
    start-block: uint,
    expected-completion: uint,
    status: (string-ascii 20),
    escrow-held: uint,
    buyer-approved: bool,
    supplier-delivered: bool
  }
)

;; Delivery Verification Data Structure
(define-map deliveries
  uint
  {
    contract-id: uint,
    supplier: principal,
    delivery-proof: (string-ascii 500),
    submitted-at: uint,
    verified: bool,
    verifier: (optional principal),
    verification-block: (optional uint)
  }
)

;; Dispute Data Structure
(define-map disputes
  uint
  {
    contract-id: uint,
    initiator: principal,
    respondent: principal,
    reason: (string-ascii 500),
    evidence: (string-ascii 500),
    created-at: uint,
    resolved: bool,
    resolution: (optional (string-ascii 500)),
    resolver: (optional principal)
  }
)

;; Supplier Registration
(define-public (register-supplier (business-name (string-ascii 100)))
  (let
    (
      (supplier-id (var-get next-supplier-id))
      (existing-supplier (map-get? supplier-lookup tx-sender))
    )
    (asserts! (is-none existing-supplier) err-already-exists)
    (try! (stx-transfer? supplier-deposit tx-sender (as-contract tx-sender)))
    (map-set suppliers supplier-id
      {
        owner: tx-sender,
        business-name: business-name,
        registration-block: stacks-block-height,
        verified: false,
        reputation-score: u50,
        completed-contracts: u0,
        total-value-delivered: u0,
        deposit-amount: supplier-deposit,
        active: true
      }
    )
    (map-set supplier-lookup tx-sender supplier-id)
    (var-set next-supplier-id (+ supplier-id u1))
    (ok supplier-id)
  )
)

;; Verify Supplier (Owner Only)
(define-public (verify-supplier (supplier-id uint))
  (let
    (
      (supplier-data (unwrap! (map-get? suppliers supplier-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get verified supplier-data)) err-already-verified)
    (map-set suppliers supplier-id
      (merge supplier-data { verified: true })
    )
    (ok true)
  )
)

;; Create Procurement Request
(define-public (create-procurement-request 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (budget uint)
  (deadline uint)
  (category (string-ascii 50))
  )
  (let
    (
      (request-id (var-get next-request-id))
    )
    (asserts! (> budget u0) err-invalid-amount)
    (asserts! (> deadline stacks-block-height) err-deadline-passed)
    (map-set procurement-requests request-id
      {
        buyer: tx-sender,
        title: title,
        description: description,
        budget: budget,
        deadline: deadline,
        created-at: stacks-block-height,
        status: "open",
        winning-bid-id: none,
        escrow-amount: u0,
        category: category
      }
    )
    (map-set request-bids request-id (list))
    (var-set next-request-id (+ request-id u1))
    (ok request-id)
  )
)

;; Submit Bid
(define-public (submit-bid
  (request-id uint)
  (bid-amount uint)
  (delivery-timeline uint)
  (proposal (string-ascii 500))
  )
  (let
    (
      (bid-id (var-get next-bid-id))
      (request-data (unwrap! (map-get? procurement-requests request-id) err-not-found))
      (supplier-id (unwrap! (map-get? supplier-lookup tx-sender) err-unauthorized))
      (supplier-data (unwrap! (map-get? suppliers supplier-id) err-not-found))
      (existing-bids (default-to (list) (map-get? request-bids request-id)))
    )
    (asserts! (get verified supplier-data) err-not-verified)
    (asserts! (get active supplier-data) err-unauthorized)
    (asserts! (is-eq (get status request-data) "open") err-invalid-status)
    (asserts! (<= stacks-block-height (get deadline request-data)) err-deadline-passed)
    (asserts! (> bid-amount u0) err-invalid-amount)
    (asserts! (<= bid-amount (get budget request-data)) err-invalid-bid)
    (map-set bids bid-id
      {
        request-id: request-id,
        supplier-id: supplier-id,
        supplier-principal: tx-sender,
        bid-amount: bid-amount,
        delivery-timeline: delivery-timeline,
        proposal: proposal,
        submitted-at: stacks-block-height,
        status: "pending"
      }
    )
    (map-set request-bids request-id (unwrap-panic (as-max-len? (append existing-bids bid-id) u50)))
    (var-set next-bid-id (+ bid-id u1))
    (ok bid-id)
  )
)

;; Award Contract
(define-public (award-contract (request-id uint) (bid-id uint))
  (let
    (
      (request-data (unwrap! (map-get? procurement-requests request-id) err-not-found))
      (bid-data (unwrap! (map-get? bids bid-id) err-not-found))
      (contract-id (var-get next-contract-id))
      (escrow-amount (get bid-amount bid-data))
    )
    (asserts! (is-eq tx-sender (get buyer request-data)) err-unauthorized)
    (asserts! (is-eq (get status request-data) "open") err-invalid-status)
    (asserts! (is-eq (get request-id bid-data) request-id) err-invalid-bid)
    (try! (stx-transfer? escrow-amount tx-sender (as-contract tx-sender)))
    (map-set procurement-requests request-id
      (merge request-data 
        { 
          status: "awarded",
          winning-bid-id: (some bid-id),
          escrow-amount: escrow-amount
        }
      )
    )
    (map-set bids bid-id
      (merge bid-data { status: "accepted" })
    )
    (map-set procurement-contracts contract-id
      {
        request-id: request-id,
        bid-id: bid-id,
        buyer: (get buyer request-data),
        supplier: (get supplier-principal bid-data),
        contract-amount: escrow-amount,
        start-block: stacks-block-height,
        expected-completion: (+ stacks-block-height (get delivery-timeline bid-data)),
        status: "active",
        escrow-held: escrow-amount,
        buyer-approved: false,
        supplier-delivered: false
      }
    )
    (var-set next-contract-id (+ contract-id u1))
    (ok contract-id)
  )
)

;; Submit Delivery
(define-public (submit-delivery
  (contract-id uint)
  (delivery-proof (string-ascii 500))
  )
  (let
    (
      (contract-data (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
      (delivery-id (var-get next-delivery-id))
    )
    (asserts! (is-eq tx-sender (get supplier contract-data)) err-unauthorized)
    (asserts! (is-eq (get status contract-data) "active") err-invalid-status)
    (map-set deliveries delivery-id
      {
        contract-id: contract-id,
        supplier: tx-sender,
        delivery-proof: delivery-proof,
        submitted-at: stacks-block-height,
        verified: false,
        verifier: none,
        verification-block: none
      }
    )
    (map-set procurement-contracts contract-id
      (merge contract-data { supplier-delivered: true })
    )
    (var-set next-delivery-id (+ delivery-id u1))
    (ok delivery-id)
  )
)

;; Approve Delivery and Release Payment
(define-public (approve-delivery (contract-id uint) (delivery-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
      (delivery-data (unwrap! (map-get? deliveries delivery-id) err-not-found))
      (supplier-id (unwrap! (map-get? supplier-lookup (get supplier contract-data)) err-not-found))
      (supplier-data (unwrap! (map-get? suppliers supplier-id) err-not-found))
      (payment-amount (get escrow-held contract-data))
      (fee-amount (/ (* payment-amount (var-get platform-fee-percentage)) u100))
      (supplier-payment (- payment-amount fee-amount))
    )
    (asserts! (is-eq tx-sender (get buyer contract-data)) err-unauthorized)
    (asserts! (is-eq (get contract-id delivery-data) contract-id) err-not-found)
    (asserts! (get supplier-delivered contract-data) err-invalid-status)
    (try! (as-contract (stx-transfer? supplier-payment tx-sender (get supplier contract-data))))
    (map-set deliveries delivery-id
      (merge delivery-data
        {
          verified: true,
          verifier: (some tx-sender),
          verification-block: (some stacks-block-height)
        }
      )
    )
    (map-set procurement-contracts contract-id
      (merge contract-data
        {
          status: "completed",
          buyer-approved: true,
          escrow-held: u0
        }
      )
    )
    (map-set suppliers supplier-id
      (merge supplier-data
        {
          completed-contracts: (+ (get completed-contracts supplier-data) u1),
          total-value-delivered: (+ (get total-value-delivered supplier-data) payment-amount),
          reputation-score: (if (< (get reputation-score supplier-data) u100)
                              (+ (get reputation-score supplier-data) u5)
                              u100)
        }
      )
    )
    (ok true)
  )
)

;; Create Dispute
(define-public (create-dispute
  (contract-id uint)
  (reason (string-ascii 500))
  (evidence (string-ascii 500))
  )
  (let
    (
      (contract-data (unwrap! (map-get? procurement-contracts contract-id) err-not-found))
      (dispute-id (var-get next-dispute-id))
      (is-buyer (is-eq tx-sender (get buyer contract-data)))
      (is-supplier (is-eq tx-sender (get supplier contract-data)))
      (respondent (if is-buyer (get supplier contract-data) (get buyer contract-data)))
    )
    (asserts! (or is-buyer is-supplier) err-unauthorized)
    (map-set disputes dispute-id
      {
        contract-id: contract-id,
        initiator: tx-sender,
        respondent: respondent,
        reason: reason,
        evidence: evidence,
        created-at: stacks-block-height,
        resolved: false,
        resolution: none,
        resolver: none
      }
    )
    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

;; Resolve Dispute (Owner Only)
(define-public (resolve-dispute
  (dispute-id uint)
  (resolution (string-ascii 500))
  (refund-buyer bool)
  )
  (let
    (
      (dispute-data (unwrap! (map-get? disputes dispute-id) err-not-found))
      (contract-data (unwrap! (map-get? procurement-contracts (get contract-id dispute-data)) err-not-found))
      (escrow-amount (get escrow-held contract-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get resolved dispute-data)) err-invalid-status)
    (if refund-buyer
      (try! (as-contract (stx-transfer? escrow-amount tx-sender (get buyer contract-data))))
      (try! (as-contract (stx-transfer? escrow-amount tx-sender (get supplier contract-data))))
    )
    (map-set disputes dispute-id
      (merge dispute-data
        {
          resolved: true,
          resolution: (some resolution),
          resolver: (some tx-sender)
        }
      )
    )
    (map-set procurement-contracts (get contract-id dispute-data)
      (merge contract-data
        {
          status: "disputed-resolved",
          escrow-held: u0
        }
      )
    )
    (ok true)
  )
)

;; Cancel Procurement Request
(define-public (cancel-request (request-id uint))
  (let
    (
      (request-data (unwrap! (map-get? procurement-requests request-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get buyer request-data)) err-unauthorized)
    (asserts! (is-eq (get status request-data) "open") err-cannot-cancel)
    (map-set procurement-requests request-id
      (merge request-data { status: "cancelled" })
    )
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-supplier (supplier-id uint))
  (map-get? suppliers supplier-id)
)

(define-read-only (get-supplier-by-principal (supplier-principal principal))
  (match (map-get? supplier-lookup supplier-principal)
    supplier-id (map-get? suppliers supplier-id)
    none
  )
)

(define-read-only (get-procurement-request (request-id uint))
  (map-get? procurement-requests request-id)
)

(define-read-only (get-bid (bid-id uint))
  (map-get? bids bid-id)
)

(define-read-only (get-request-bids (request-id uint))
  (map-get? request-bids request-id)
)

(define-read-only (get-contract (contract-id uint))
  (map-get? procurement-contracts contract-id)
)

(define-read-only (get-delivery (delivery-id uint))
  (map-get? deliveries delivery-id)
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes dispute-id)
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

(define-read-only (get-supplier-deposit-amount)
  supplier-deposit
)

;; title: procurement-core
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

