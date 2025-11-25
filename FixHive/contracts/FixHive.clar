;; FixHive - Decentralized Service Request and Fulfillment Platform
;; A marketplace connecting service providers with customers for various tasks and fixes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-amount (err u106))

;; Data Variables
(define-data-var request-counter uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Service Request Status
(define-constant status-open u1)
(define-constant status-assigned u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)
(define-constant status-disputed u6)

;; Data Maps
(define-map service-requests
  { request-id: uint }
  {
    customer: principal,
    provider: (optional principal),
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    budget: uint,
    status: uint,
    created-at: uint,
    completed-at: (optional uint)
  }
)

(define-map provider-profiles
  { provider: principal }
  {
    name: (string-ascii 50),
    skills: (string-ascii 200),
    rating: uint,
    completed-jobs: uint,
    active: bool
  }
)

(define-map request-bids
  { request-id: uint, provider: principal }
  {
    bid-amount: uint,
    message: (string-ascii 300),
    timestamp: uint
  }
)

(define-map escrow-balances
  { request-id: uint }
  { amount: uint }
)

;; Read-Only Functions
(define-read-only (get-service-request (request-id uint))
  (map-get? service-requests { request-id: request-id })
)

(define-read-only (get-provider-profile (provider principal))
  (map-get? provider-profiles { provider: provider })
)

(define-read-only (get-bid (request-id uint) (provider principal))
  (map-get? request-bids { request-id: request-id, provider: provider })
)

(define-read-only (get-escrow-balance (request-id uint))
  (default-to u0 (get amount (map-get? escrow-balances { request-id: request-id })))
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (get-request-counter)
  (var-get request-counter)
)

;; Public Functions

;; Create a service request
(define-public (create-service-request 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 50))
  (budget uint))
  (let
    (
      (request-id (+ (var-get request-counter) u1))
      (current-height stacks-block-height)
    )
    (asserts! (> budget u0) err-invalid-amount)
    
    ;; Transfer budget to escrow
    (try! (stx-transfer? budget tx-sender (as-contract tx-sender)))
    
    ;; Create the request
    (map-set service-requests
      { request-id: request-id }
      {
        customer: tx-sender,
        provider: none,
        title: title,
        description: description,
        category: category,
        budget: budget,
        status: status-open,
        created-at: current-height,
        completed-at: none
      }
    )
    
    ;; Store escrow balance
    (map-set escrow-balances
      { request-id: request-id }
      { amount: budget }
    )
    
    ;; Increment counter
    (var-set request-counter request-id)
    
    (ok request-id)
  )
)

;; Register as a service provider
(define-public (register-provider
  (name (string-ascii 50))
  (skills (string-ascii 200)))
  (begin
    (asserts! (is-none (map-get? provider-profiles { provider: tx-sender })) err-already-exists)
    
    (map-set provider-profiles
      { provider: tx-sender }
      {
        name: name,
        skills: skills,
        rating: u0,
        completed-jobs: u0,
        active: true
      }
    )
    (ok true)
  )
)

;; Submit a bid for a service request
(define-public (submit-bid
  (request-id uint)
  (bid-amount uint)
  (message (string-ascii 300)))
  (let
    (
      (request (unwrap! (map-get? service-requests { request-id: request-id }) err-not-found))
      (provider-profile (unwrap! (map-get? provider-profiles { provider: tx-sender }) err-unauthorized))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (get status request) status-open) err-invalid-status)
    (asserts! (get active provider-profile) err-unauthorized)
    (asserts! (> bid-amount u0) err-invalid-amount)
    
    (map-set request-bids
      { request-id: request-id, provider: tx-sender }
      {
        bid-amount: bid-amount,
        message: message,
        timestamp: current-height
      }
    )
    (ok true)
  )
)

;; Assign a provider to a request
(define-public (assign-provider (request-id uint) (provider principal))
  (let
    (
      (request (unwrap! (map-get? service-requests { request-id: request-id }) err-not-found))
      (bid (unwrap! (map-get? request-bids { request-id: request-id, provider: provider }) err-not-found))
    )
    (asserts! (is-eq (get customer request) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status request) status-open) err-invalid-status)
    
    (map-set service-requests
      { request-id: request-id }
      (merge request {
        provider: (some provider),
        status: status-assigned
      })
    )
    (ok true)
  )
)

;; Start work on assigned request
(define-public (start-work (request-id uint))
  (let
    (
      (request (unwrap! (map-get? service-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get provider request)) err-unauthorized)
    (asserts! (is-eq (get status request) status-assigned) err-invalid-status)
    
    (map-set service-requests
      { request-id: request-id }
      (merge request { status: status-in-progress })
    )
    (ok true)
  )
)

;; Complete a service request
(define-public (complete-request (request-id uint))
  (let
    (
      (request (unwrap! (map-get? service-requests { request-id: request-id }) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (some tx-sender) (get provider request)) err-unauthorized)
    (asserts! (is-eq (get status request) status-in-progress) err-invalid-status)
    
    (map-set service-requests
      { request-id: request-id }
      (merge request {
        status: status-completed,
        completed-at: (some current-height)
      })
    )
    (ok true)
  )
)

;; Release payment to provider
(define-public (release-payment (request-id uint))
  (let
    (
      (request (unwrap! (map-get? service-requests { request-id: request-id }) err-not-found))
      (escrow (get-escrow-balance request-id))
      (provider (unwrap! (get provider request) err-not-found))
      (platform-fee (/ (* escrow (var-get platform-fee-percentage)) u100))
      (provider-payment (- escrow platform-fee))
      (provider-profile (unwrap! (map-get? provider-profiles { provider: provider }) err-not-found))
    )
    (asserts! (is-eq (get customer request) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status request) status-completed) err-invalid-status)
    (asserts! (> escrow u0) err-insufficient-funds)
    
    ;; Transfer payment to provider
    (try! (as-contract (stx-transfer? provider-payment tx-sender provider)))
    
    ;; Transfer platform fee to contract owner
    (try! (as-contract (stx-transfer? platform-fee tx-sender contract-owner)))
    
    ;; Update provider stats
    (map-set provider-profiles
      { provider: provider }
      (merge provider-profile {
        completed-jobs: (+ (get completed-jobs provider-profile) u1)
      })
    )
    
    ;; Clear escrow
    (map-delete escrow-balances { request-id: request-id })
    
    (ok true)
  )
)

;; Cancel a request (only if not assigned)
(define-public (cancel-request (request-id uint))
  (let
    (
      (request (unwrap! (map-get? service-requests { request-id: request-id }) err-not-found))
      (escrow (get-escrow-balance request-id))
    )
    (asserts! (is-eq (get customer request) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status request) status-open) err-invalid-status)
    
    ;; Refund escrow to customer
    (try! (as-contract (stx-transfer? escrow tx-sender (get customer request))))
    
    ;; Update request status
    (map-set service-requests
      { request-id: request-id }
      (merge request { status: status-cancelled })
    )
    
    ;; Clear escrow
    (map-delete escrow-balances { request-id: request-id })
    
    (ok true)
  )
)

;; Update provider rating (called by customer after payment)
(define-public (rate-provider (provider principal) (rating uint))
  (let
    (
      (provider-profile (unwrap! (map-get? provider-profiles { provider: provider }) err-not-found))
      (current-rating (get rating provider-profile))
      (completed-jobs (get completed-jobs provider-profile))
      (new-rating (if (is-eq current-rating u0)
                     rating
                     (/ (+ (* current-rating completed-jobs) rating) (+ completed-jobs u1))))
    )
    (asserts! (<= rating u5) err-invalid-amount)
    (asserts! (> rating u0) err-invalid-amount)
    
    (map-set provider-profiles
      { provider: provider }
      (merge provider-profile { rating: new-rating })
    )
    (ok true)
  )
)

;; Admin function to update platform fee
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-amount) ;; Max 20% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)