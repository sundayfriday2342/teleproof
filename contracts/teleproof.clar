;; TeleProof - Blockchain Telemedicine Verification System
;; A decentralized system for certifying and verifying healthcare practitioner identities

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-INVALID-VERIFICATION-LEVEL (err u103))
(define-constant ERR-LICENSE-EXPIRED (err u104))
(define-constant ERR-ALREADY-VERIFIED (err u105))
(define-constant ERR-INVALID-STATUS (err u106))
(define-constant ERR-NOT-VERIFIER (err u107))
(define-constant ERR-SELF-VERIFICATION (err u108))
(define-constant ERR-INVALID-EXPIRATION (err u109))
(define-constant ERR-REVOKED (err u110))

;; Verification levels
(define-constant VERIFICATION-LEVEL-NONE u0)
(define-constant VERIFICATION-LEVEL-BASIC u1)
(define-constant VERIFICATION-LEVEL-STANDARD u2)
(define-constant VERIFICATION-LEVEL-ADVANCED u3)
(define-constant VERIFICATION-LEVEL-FULL u4)

;; Practitioner status
(define-constant STATUS-PENDING u0)
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-SUSPENDED u2)
(define-constant STATUS-REVOKED u3)

;; Data Variables
(define-data-var total-practitioners uint u0)
(define-data-var total-verifications uint u0)
(define-data-var total-verifiers uint u0)

;; Data Maps

;; Main practitioner registry
(define-map practitioners
  principal
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    specialization: (string-ascii 100),
    registration-date: uint,
    license-expiration: uint,
    verification-level: uint,
    status: uint,
    total-verifications: uint,
    last-updated: uint
  }
)

;; Verification authorities
(define-map verifiers
  principal
  {
    name: (string-ascii 100),
    institution: (string-ascii 100),
    authorized-date: uint,
    total-verifications-performed: uint,
    is-active: bool
  }
)

;; Verification history records
(define-map verification-history
  { practitioner: principal, verification-id: uint }
  {
    verifier: principal,
    verification-level: uint,
    verification-date: uint,
    notes: (string-ascii 200),
    previous-level: uint
  }
)

;; License history for compliance tracking
(define-map license-records
  { practitioner: principal, record-id: uint }
  {
    license-number: (string-ascii 50),
    issue-date: uint,
    expiration-date: uint,
    issuing-authority: (string-ascii 100),
    is-current: bool
  }
)

;; Specialization certifications
(define-map specialization-certs
  { practitioner: principal, cert-id: uint }
  {
    specialization: (string-ascii 100),
    certification-date: uint,
    certifying-body: (string-ascii 100),
    is-active: bool
  }
)

;; Verification count per practitioner
(define-map practitioner-verification-count
  principal
  uint
)

;; License record count per practitioner
(define-map practitioner-license-count
  principal
  uint
)

;; Specialization count per practitioner
(define-map practitioner-specialization-count
  principal
  uint
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is an active verifier
(define-private (is-active-verifier (verifier principal))
  (match (map-get? verifiers verifier)
    verifier-data (get is-active verifier-data)
    false
  )
)

;; Check if practitioner exists
(define-private (practitioner-exists (practitioner principal))
  (is-some (map-get? practitioners practitioner))
)

;; Get current verification count for practitioner
(define-private (get-verification-count (practitioner principal))
  (default-to u0 (map-get? practitioner-verification-count practitioner))
)

;; Get current license record count for practitioner
(define-private (get-license-record-count (practitioner principal))
  (default-to u0 (map-get? practitioner-license-count practitioner))
)

;; Get current specialization count for practitioner
(define-private (get-specialization-count (practitioner principal))
  (default-to u0 (map-get? practitioner-specialization-count practitioner))
)

;; Increment verification count
(define-private (increment-verification-count (practitioner principal))
  (let
    (
      (current-count (get-verification-count practitioner))
    )
    (map-set practitioner-verification-count practitioner (+ current-count u1))
    (+ current-count u1)
  )
)

;; Public Functions

;; Register a new practitioner
(define-public (register-practitioner 
  (name (string-ascii 100))
  (license-number (string-ascii 50))
  (specialization (string-ascii 100))
  (license-expiration uint)
  )
  (let
    (
      (practitioner tx-sender)
    )
    (asserts! (not (practitioner-exists practitioner)) ERR-ALREADY-REGISTERED)
    (asserts! (> license-expiration stacks-block-height) ERR-INVALID-EXPIRATION)
    
    (map-set practitioners
      practitioner
      {
        name: name,
        license-number: license-number,
        specialization: specialization,
        registration-date: stacks-block-height,
        license-expiration: license-expiration,
        verification-level: VERIFICATION-LEVEL-NONE,
        status: STATUS-PENDING,
        total-verifications: u0,
        last-updated: stacks-block-height
      }
    )
    
    ;; Add initial license record
    (map-set license-records
      { practitioner: practitioner, record-id: u0 }
      {
        license-number: license-number,
        issue-date: stacks-block-height,
        expiration-date: license-expiration,
        issuing-authority: "Initial Registration",
        is-current: true
      }
    )
    
    (map-set practitioner-license-count practitioner u1)
    (var-set total-practitioners (+ (var-get total-practitioners) u1))
    
    (ok true)
  )
)

;; Add a verifier (only contract owner)
(define-public (add-verifier
  (verifier principal)
  (name (string-ascii 100))
  (institution (string-ascii 100))
  )
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (map-set verifiers
      verifier
      {
        name: name,
        institution: institution,
        authorized-date: stacks-block-height,
        total-verifications-performed: u0,
        is-active: true
      }
    )
    
    (var-set total-verifiers (+ (var-get total-verifiers) u1))
    (ok true)
  )
)

;; Deactivate a verifier (only contract owner)
(define-public (deactivate-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (match (map-get? verifiers verifier)
      verifier-data
        (begin
          (map-set verifiers
            verifier
            (merge verifier-data { is-active: false })
          )
          (ok true)
        )
      ERR-NOT-AUTHORIZED
    )
  )
)

;; Verify a practitioner (only active verifiers)
(define-public (verify-practitioner
  (practitioner principal)
  (verification-level uint)
  (notes (string-ascii 200))
  )
  (let
    (
      (verifier tx-sender)
      (verification-count (get-verification-count practitioner))
    )
    (asserts! (is-active-verifier verifier) ERR-NOT-VERIFIER)
    (asserts! (not (is-eq verifier practitioner)) ERR-SELF-VERIFICATION)
    (asserts! (practitioner-exists practitioner) ERR-NOT-REGISTERED)
    (asserts! (<= verification-level VERIFICATION-LEVEL-FULL) ERR-INVALID-VERIFICATION-LEVEL)
    
    (match (map-get? practitioners practitioner)
      practitioner-data
        (let
          (
            (previous-level (get verification-level practitioner-data))
            (new-verification-id (increment-verification-count practitioner))
          )
          ;; Update practitioner verification level and status
          (map-set practitioners
            practitioner
            (merge practitioner-data
              {
                verification-level: verification-level,
                status: (if (>= verification-level VERIFICATION-LEVEL-STANDARD) STATUS-ACTIVE STATUS-PENDING),
                total-verifications: new-verification-id,
                last-updated: stacks-block-height
              }
            )
          )
          
          ;; Record verification history
          (map-set verification-history
            { practitioner: practitioner, verification-id: verification-count }
            {
              verifier: verifier,
              verification-level: verification-level,
              verification-date: stacks-block-height,
              notes: notes,
              previous-level: previous-level
            }
          )
          
          ;; Update verifier stats
          (match (map-get? verifiers verifier)
            verifier-data
              (map-set verifiers
                verifier
                (merge verifier-data
                  {
                    total-verifications-performed: (+ (get total-verifications-performed verifier-data) u1)
                  }
                )
              )
            false
          )
          
          (var-set total-verifications (+ (var-get total-verifications) u1))
          (ok true)
        )
      ERR-NOT-REGISTERED
    )
  )
)

;; Update practitioner information
(define-public (update-practitioner-info
  (name (string-ascii 100))
  (specialization (string-ascii 100))
  )
  (let
    (
      (practitioner tx-sender)
    )
    (asserts! (practitioner-exists practitioner) ERR-NOT-REGISTERED)
    
    (match (map-get? practitioners practitioner)
      practitioner-data
        (begin
          (map-set practitioners
            practitioner
            (merge practitioner-data
              {
                name: name,
                specialization: specialization,
                last-updated: stacks-block-height
              }
            )
          )
          (ok true)
        )
      ERR-NOT-REGISTERED
    )
  )
)

;; Renew license
(define-public (renew-license
  (new-license-number (string-ascii 50))
  (new-expiration uint)
  (issuing-authority (string-ascii 100))
  )
  (let
    (
      (practitioner tx-sender)
      (record-count (get-license-record-count practitioner))
    )
    (asserts! (practitioner-exists practitioner) ERR-NOT-REGISTERED)
    (asserts! (> new-expiration stacks-block-height) ERR-INVALID-EXPIRATION)
    
    (match (map-get? practitioners practitioner)
      practitioner-data
        (begin
          ;; Update main practitioner record
          (map-set practitioners
            practitioner
            (merge practitioner-data
              {
                license-number: new-license-number,
                license-expiration: new-expiration,
                last-updated: stacks-block-height
              }
            )
          )
          
          ;; Add new license record
          (map-set license-records
            { practitioner: practitioner, record-id: record-count }
            {
              license-number: new-license-number,
              issue-date: stacks-block-height,
              expiration-date: new-expiration,
              issuing-authority: issuing-authority,
              is-current: true
            }
          )
          
          (map-set practitioner-license-count practitioner (+ record-count u1))
          (ok true)
        )
      ERR-NOT-REGISTERED
    )
  )
)

;; Add specialization certification
(define-public (add-specialization
  (specialization (string-ascii 100))
  (certifying-body (string-ascii 100))
  )
  (let
    (
      (practitioner tx-sender)
      (spec-count (get-specialization-count practitioner))
    )
    (asserts! (practitioner-exists practitioner) ERR-NOT-REGISTERED)
    
    (map-set specialization-certs
      { practitioner: practitioner, cert-id: spec-count }
      {
        specialization: specialization,
        certification-date: stacks-block-height,
        certifying-body: certifying-body,
        is-active: true
      }
    )
    
    (map-set practitioner-specialization-count practitioner (+ spec-count u1))
    (ok true)
  )
)

;; Suspend practitioner (only verifiers)
(define-public (suspend-practitioner (practitioner principal))
  (begin
    (asserts! (is-active-verifier tx-sender) ERR-NOT-VERIFIER)
    (asserts! (practitioner-exists practitioner) ERR-NOT-REGISTERED)
    
    (match (map-get? practitioners practitioner)
      practitioner-data
        (begin
          (map-set practitioners
            practitioner
            (merge practitioner-data
              {
                status: STATUS-SUSPENDED,
                last-updated: stacks-block-height
              }
            )
          )
          (ok true)
        )
      ERR-NOT-REGISTERED
    )
  )
)

;; Revoke practitioner credentials (only contract owner)
(define-public (revoke-practitioner (practitioner principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (practitioner-exists practitioner) ERR-NOT-REGISTERED)
    
    (match (map-get? practitioners practitioner)
      practitioner-data
        (begin
          (map-set practitioners
            practitioner
            (merge practitioner-data
              {
                status: STATUS-REVOKED,
                verification-level: VERIFICATION-LEVEL-NONE,
                last-updated: stacks-block-height
              }
            )
          )
          (ok true)
        )
      ERR-NOT-REGISTERED
    )
  )
)

;; Reactivate practitioner (only verifiers)
(define-public (reactivate-practitioner (practitioner principal))
  (begin
    (asserts! (is-active-verifier tx-sender) ERR-NOT-VERIFIER)
    (asserts! (practitioner-exists practitioner) ERR-NOT-REGISTERED)
    
    (match (map-get? practitioners practitioner)
      practitioner-data
        (begin
          (asserts! (not (is-eq (get status practitioner-data) STATUS-REVOKED)) ERR-REVOKED)
          (asserts! (> (get license-expiration practitioner-data) stacks-block-height) ERR-LICENSE-EXPIRED)
          
          (map-set practitioners
            practitioner
            (merge practitioner-data
              {
                status: STATUS-ACTIVE,
                last-updated: stacks-block-height
              }
            )
          )
          (ok true)
        )
      ERR-NOT-REGISTERED
    )
  )
)

;; Read-only Functions

;; Get practitioner information
(define-read-only (get-practitioner-info (practitioner principal))
  (map-get? practitioners practitioner)
)

;; Get verifier information
(define-read-only (get-verifier-info (verifier principal))
  (map-get? verifiers verifier)
)

;; Get verification history entry
(define-read-only (get-verification-record (practitioner principal) (verification-id uint))
  (map-get? verification-history { practitioner: practitioner, verification-id: verification-id })
)

;; Get license record
(define-read-only (get-license-record (practitioner principal) (record-id uint))
  (map-get? license-records { practitioner: practitioner, record-id: record-id })
)

;; Get specialization certification
(define-read-only (get-specialization-cert (practitioner principal) (cert-id uint))
  (map-get? specialization-certs { practitioner: practitioner, cert-id: cert-id })
)

;; Check if practitioner is verified at minimum level
(define-read-only (is-verified (practitioner principal) (minimum-level uint))
  (match (map-get? practitioners practitioner)
    practitioner-data
      (and
        (>= (get verification-level practitioner-data) minimum-level)
        (is-eq (get status practitioner-data) STATUS-ACTIVE)
        (> (get license-expiration practitioner-data) stacks-block-height)
      )
    false
  )
)

;; Check if practitioner is active
(define-read-only (is-practitioner-active (practitioner principal))
  (match (map-get? practitioners practitioner)
    practitioner-data
      (and
        (is-eq (get status practitioner-data) STATUS-ACTIVE)
        (> (get license-expiration practitioner-data) stacks-block-height)
      )
    false
  )
)

;; Get total practitioners count
(define-read-only (get-total-practitioners)
  (ok (var-get total-practitioners))
)

;; Get total verifications count
(define-read-only (get-total-verifications)
  (ok (var-get total-verifications))
)

;; Get total verifiers count
(define-read-only (get-total-verifiers)
  (ok (var-get total-verifiers))
)

;; Get practitioner's total verifications
(define-read-only (get-practitioner-verification-count (practitioner principal))
  (ok (get-verification-count practitioner))
)

;; Get practitioner's license record count
(define-read-only (get-practitioner-license-record-count (practitioner principal))
  (ok (get-license-record-count practitioner))
)

;; Get practitioner's specialization count
(define-read-only (get-practitioner-specialization-count (practitioner principal))
  (ok (get-specialization-count practitioner))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

;; title: teleproof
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

