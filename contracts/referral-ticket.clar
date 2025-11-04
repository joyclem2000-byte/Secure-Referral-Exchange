;; Referral Ticket Contract
;; Manages referral requests with origin, target specialty, urgency, and document integrity

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TICKET-NOT-FOUND (err u101))
(define-constant ERR-INVALID-URGENCY (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-INPUT (err u104))
(define-constant ERR-TICKET-CLOSED (err u105))

;; Urgency levels
(define-constant URGENCY-ROUTINE u1)
(define-constant URGENCY-URGENT u2)
(define-constant URGENCY-EMERGENCY u3)

;; Data Variables
(define-data-var ticket-counter uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map referral-tickets
  uint
  {
    ticket-id: uint,
    creator: principal,
    origin-provider: (string-ascii 100),
    target-specialty: (string-ascii 100),
    urgency: uint,
    patient-ref: (string-ascii 50),
    document-checksum: (buff 32),
    additional-notes: (string-utf8 500),
    created-at: uint,
    updated-at: uint,
    is-closed: bool
  }
)

(define-map ticket-owner
  uint
  principal
)

(define-map provider-ticket-count
  principal
  uint
)

(define-map urgency-count
  uint
  uint
)

;; Read-only functions

(define-read-only (get-ticket (ticket-id uint))
  (map-get? referral-tickets ticket-id)
)

(define-read-only (get-ticket-owner (ticket-id uint))
  (map-get? ticket-owner ticket-id)
)

(define-read-only (get-ticket-counter)
  (var-get ticket-counter)
)

(define-read-only (get-provider-ticket-count (provider principal))
  (default-to u0 (map-get? provider-ticket-count provider))
)

(define-read-only (get-urgency-count (urgency uint))
  (default-to u0 (map-get? urgency-count urgency))
)

(define-read-only (is-valid-urgency (urgency uint))
  (or 
    (is-eq urgency URGENCY-ROUTINE)
    (or 
      (is-eq urgency URGENCY-URGENT)
      (is-eq urgency URGENCY-EMERGENCY)
    )
  )
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (is-ticket-owner (ticket-id uint) (caller principal))
  (match (map-get? ticket-owner ticket-id)
    owner (is-eq owner caller)
    false
  )
)

(define-read-only (get-ticket-details (ticket-id uint))
  (match (map-get? referral-tickets ticket-id)
    ticket (ok ticket)
    ERR-TICKET-NOT-FOUND
  )
)

;; Public functions

(define-public (create-referral-ticket 
  (origin-provider (string-ascii 100))
  (target-specialty (string-ascii 100))
  (urgency uint)
  (patient-ref (string-ascii 50))
  (document-checksum (buff 32))
  (additional-notes (string-utf8 500))
)
  (let 
    (
      (new-ticket-id (+ (var-get ticket-counter) u1))
      (current-block stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-urgency urgency) ERR-INVALID-URGENCY)
    (asserts! (> (len origin-provider) u0) ERR-INVALID-INPUT)
    (asserts! (> (len target-specialty) u0) ERR-INVALID-INPUT)
    (asserts! (> (len patient-ref) u0) ERR-INVALID-INPUT)
    
    ;; Create ticket
    (map-set referral-tickets new-ticket-id {
      ticket-id: new-ticket-id,
      creator: tx-sender,
      origin-provider: origin-provider,
      target-specialty: target-specialty,
      urgency: urgency,
      patient-ref: patient-ref,
      document-checksum: document-checksum,
      additional-notes: additional-notes,
      created-at: current-block,
      updated-at: current-block,
      is-closed: false
    })
    
    ;; Set ticket owner
    (map-set ticket-owner new-ticket-id tx-sender)
    
    ;; Update counters
    (var-set ticket-counter new-ticket-id)
    (map-set provider-ticket-count 
      tx-sender 
      (+ (get-provider-ticket-count tx-sender) u1)
    )
    (map-set urgency-count 
      urgency 
      (+ (get-urgency-count urgency) u1)
    )
    
    (ok new-ticket-id)
  )
)

(define-public (update-ticket-notes 
  (ticket-id uint)
  (new-notes (string-utf8 500))
)
  (let 
    (
      (ticket (unwrap! (map-get? referral-tickets ticket-id) ERR-TICKET-NOT-FOUND))
    )
    ;; Validate authorization
    (asserts! (is-ticket-owner ticket-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-closed ticket)) ERR-TICKET-CLOSED)
    
    ;; Update ticket
    (map-set referral-tickets ticket-id 
      (merge ticket {
        additional-notes: new-notes,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (close-ticket (ticket-id uint))
  (let 
    (
      (ticket (unwrap! (map-get? referral-tickets ticket-id) ERR-TICKET-NOT-FOUND))
    )
    ;; Validate authorization
    (asserts! (is-ticket-owner ticket-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-closed ticket)) ERR-TICKET-CLOSED)
    
    ;; Close ticket
    (map-set referral-tickets ticket-id 
      (merge ticket {
        is-closed: true,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (update-document-checksum 
  (ticket-id uint)
  (new-checksum (buff 32))
)
  (let 
    (
      (ticket (unwrap! (map-get? referral-tickets ticket-id) ERR-TICKET-NOT-FOUND))
    )
    ;; Validate authorization
    (asserts! (is-ticket-owner ticket-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-closed ticket)) ERR-TICKET-CLOSED)
    
    ;; Update checksum
    (map-set referral-tickets ticket-id 
      (merge ticket {
        document-checksum: new-checksum,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Admin functions

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Initialize
(begin
  (map-set urgency-count URGENCY-ROUTINE u0)
  (map-set urgency-count URGENCY-URGENT u0)
  (map-set urgency-count URGENCY-EMERGENCY u0)
)

;; title: referral-ticket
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

