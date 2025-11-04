;; Status Audit Contract
;; Tracks referral ticket lifecycle with status changes, timestamps, and reason codes

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-AUDIT-NOT-FOUND (err u201))
(define-constant ERR-INVALID-STATUS (err u202))
(define-constant ERR-ALREADY-EXISTS (err u203))
(define-constant ERR-INVALID-INPUT (err u204))
(define-constant ERR-INVALID-TRANSITION (err u205))

;; Status codes
(define-constant STATUS-PENDING u1)
(define-constant STATUS-ACCEPTED u2)
(define-constant STATUS-SCHEDULED u3)
(define-constant STATUS-IN-PROGRESS u4)
(define-constant STATUS-COMPLETED u5)
(define-constant STATUS-REJECTED u6)
(define-constant STATUS-CANCELLED u7)

;; Data Variables
(define-data-var audit-counter uint u0)
(define-data-var total-audits uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map status-audits
  uint ;; audit-id
  {
    audit-id: uint,
    ticket-id: uint,
    status: uint,
    reason-code: (string-ascii 50),
    notes: (string-utf8 500),
    updated-by: principal,
    timestamp: uint,
    previous-status: uint
  }
)

(define-map ticket-current-status
  uint ;; ticket-id
  uint ;; current status
)

(define-map ticket-audit-history
  { ticket-id: uint, index: uint }
  uint ;; audit-id
)

(define-map ticket-audit-count
  uint ;; ticket-id
  uint ;; count of audits
)

(define-map status-statistics
  uint ;; status code
  uint ;; count
)

(define-map authorized-auditors
  principal
  bool
)

;; Read-only functions

(define-read-only (get-audit (audit-id uint))
  (map-get? status-audits audit-id)
)

(define-read-only (get-current-status (ticket-id uint))
  (map-get? ticket-current-status ticket-id)
)

(define-read-only (get-audit-count (ticket-id uint))
  (default-to u0 (map-get? ticket-audit-count ticket-id))
)

(define-read-only (get-ticket-audit (ticket-id uint) (index uint))
  (match (map-get? ticket-audit-history { ticket-id: ticket-id, index: index })
    audit-id (map-get? status-audits audit-id)
    none
  )
)

(define-read-only (get-status-count (status uint))
  (default-to u0 (map-get? status-statistics status))
)

(define-read-only (get-total-audits)
  (var-get total-audits)
)

(define-read-only (is-valid-status (status uint))
  (or 
    (is-eq status STATUS-PENDING)
    (or
      (is-eq status STATUS-ACCEPTED)
      (or
        (is-eq status STATUS-SCHEDULED)
        (or
          (is-eq status STATUS-IN-PROGRESS)
          (or
            (is-eq status STATUS-COMPLETED)
            (or
              (is-eq status STATUS-REJECTED)
              (is-eq status STATUS-CANCELLED)
            )
          )
        )
      )
    )
  )
)

(define-read-only (is-authorized-auditor (auditor principal))
  (default-to false (map-get? authorized-auditors auditor))
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (get-audit-details (audit-id uint))
  (match (map-get? status-audits audit-id)
    audit (ok audit)
    ERR-AUDIT-NOT-FOUND
  )
)

(define-read-only (get-ticket-status-history (ticket-id uint))
  (let
    (
      (count (get-audit-count ticket-id))
    )
    (ok {
      ticket-id: ticket-id,
      audit-count: count,
      current-status: (get-current-status ticket-id)
    })
  )
)

;; Public functions

(define-public (create-audit
  (ticket-id uint)
  (status uint)
  (reason-code (string-ascii 50))
  (notes (string-utf8 500))
)
  (let
    (
      (new-audit-id (+ (var-get audit-counter) u1))
      (current-status (default-to u0 (get-current-status ticket-id)))
      (audit-index (get-audit-count ticket-id))
    )
    ;; Validate inputs
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-status status) ERR-INVALID-STATUS)
    (asserts! (> (len reason-code) u0) ERR-INVALID-INPUT)
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-auditor tx-sender)) ERR-NOT-AUTHORIZED)
    
    ;; Create audit entry
    (map-set status-audits new-audit-id {
      audit-id: new-audit-id,
      ticket-id: ticket-id,
      status: status,
      reason-code: reason-code,
      notes: notes,
      updated-by: tx-sender,
      timestamp: stacks-block-height,
      previous-status: current-status
    })
    
    ;; Update ticket current status
    (map-set ticket-current-status ticket-id status)
    
    ;; Add to ticket history
    (map-set ticket-audit-history 
      { ticket-id: ticket-id, index: audit-index }
      new-audit-id
    )
    
    ;; Update counters
    (var-set audit-counter new-audit-id)
    (var-set total-audits (+ (var-get total-audits) u1))
    (map-set ticket-audit-count 
      ticket-id 
      (+ audit-index u1)
    )
    (map-set status-statistics
      status
      (+ (get-status-count status) u1)
    )
    
    (ok new-audit-id)
  )
)

(define-public (update-ticket-status
  (ticket-id uint)
  (new-status uint)
  (reason-code (string-ascii 50))
  (notes (string-utf8 500))
)
  (begin
    ;; Validate
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-auditor tx-sender)) ERR-NOT-AUTHORIZED)
    
    ;; Create audit for status change
    (create-audit ticket-id new-status reason-code notes)
  )
)

(define-public (add-authorized-auditor (auditor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-auditors auditor true)
    (ok true)
  )
)

(define-public (remove-authorized-auditor (auditor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-delete authorized-auditors auditor)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

(define-public (bulk-status-update
  (updates (list 10 {
    ticket-id: uint,
    status: uint,
    reason-code: (string-ascii 50),
    notes: (string-utf8 500)
  }))
)
  (begin
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-auditor tx-sender)) ERR-NOT-AUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    
    (ok (map process-bulk-update updates))
  )
)

;; Private functions

(define-private (process-bulk-update (update-data {
  ticket-id: uint,
  status: uint,
  reason-code: (string-ascii 50),
  notes: (string-utf8 500)
}))
  (create-audit 
    (get ticket-id update-data)
    (get status update-data)
    (get reason-code update-data)
    (get notes update-data)
  )
)

;; Initialize status statistics
(begin
  (map-set status-statistics STATUS-PENDING u0)
  (map-set status-statistics STATUS-ACCEPTED u0)
  (map-set status-statistics STATUS-SCHEDULED u0)
  (map-set status-statistics STATUS-IN-PROGRESS u0)
  (map-set status-statistics STATUS-COMPLETED u0)
  (map-set status-statistics STATUS-REJECTED u0)
  (map-set status-statistics STATUS-CANCELLED u0)
  (map-set authorized-auditors CONTRACT-OWNER true)
)

;; title: status-audit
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

