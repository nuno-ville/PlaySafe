;; title: PlaySafe
;; version: 1.0.0
;; summary: Tokenized toy manufacturing safety reports with oracle-based compliance verification
;; description: A smart contract that tokenizes toy manufacturing safety reports as NFTs,
;;              using oracle input for on-chain compliance verification against safety standards.

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; Non-fungible token for safety reports
(define-non-fungible-token safety-report uint)

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-REPORT-NOT-FOUND (err u101))
(define-constant ERR-REPORT-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-ORACLE-NOT-SET (err u104))
(define-constant ERR-ALREADY-VERIFIED (err u105))
(define-constant ERR-INVALID-COMPLIANCE-SCORE (err u106))
(define-constant ERR-MANUFACTURER-NOT-REGISTERED (err u107))
(define-constant ERR-EMPTY-STRING (err u108))

;; Compliance status codes
(define-constant STATUS-PENDING u0)
(define-constant STATUS-COMPLIANT u1)
(define-constant STATUS-NON-COMPLIANT u2)
(define-constant STATUS-REQUIRES-REVIEW u3)

;; Compliance threshold (score out of 100)
(define-constant COMPLIANCE-THRESHOLD u80)

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Oracle address for compliance verification
(define-data-var oracle-address (optional principal) none)

;; Report ID counter
(define-data-var report-id-counter uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; Safety report data
(define-map safety-reports
    uint
    {
        manufacturer: principal,
        product-name: (string-ascii 64),
        product-category: (string-ascii 32),
        report-hash: (buff 32),
        submission-timestamp: uint,
        compliance-status: uint,
        compliance-score: uint,
        verified: bool,
        verification-timestamp: uint
    }
)

;; Registered manufacturers
(define-map registered-manufacturers
    principal
    {
        company-name: (string-ascii 64),
        registration-timestamp: uint,
        total-reports: uint,
        compliant-reports: uint,
        active: bool
    }
)

;; Oracle verification records
(define-map oracle-verifications
    uint
    {
        oracle: principal,
        verification-timestamp: uint,
        compliance-score: uint,
        notes-hash: (buff 32)
    }
)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is the oracle
(define-private (is-oracle)
    (match (var-get oracle-address)
        oracle (is-eq tx-sender oracle)
        false
    )
)

;; Determine compliance status based on score
(define-private (get-compliance-status (score uint))
    (if (>= score COMPLIANCE-THRESHOLD)
        STATUS-COMPLIANT
        (if (>= score u60)
            STATUS-REQUIRES-REVIEW
            STATUS-NON-COMPLIANT
        )
    )
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Set the oracle address (owner only)
(define-public (set-oracle (new-oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set oracle-address (some new-oracle))
        (ok true)
    )
)

;; Register a new manufacturer
(define-public (register-manufacturer (company-name (string-ascii 64)))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (> (len company-name) u0) ERR-EMPTY-STRING)
        (asserts! (is-none (map-get? registered-manufacturers caller)) ERR-REPORT-ALREADY-EXISTS)
        (map-set registered-manufacturers caller
            {
                company-name: company-name,
                registration-timestamp: stacks-block-height,
                total-reports: u0,
                compliant-reports: u0,
                active: true
            }
        )
        (ok true)
    )
)

;; Submit a new safety report (mints NFT)
(define-public (submit-safety-report
    (product-name (string-ascii 64))
    (product-category (string-ascii 32))
    (report-hash (buff 32)))
    (let
        (
            (caller tx-sender)
            (new-report-id (+ (var-get report-id-counter) u1))
            (manufacturer-data (unwrap! (map-get? registered-manufacturers caller) ERR-MANUFACTURER-NOT-REGISTERED))
        )
        ;; Validate inputs
        (asserts! (> (len product-name) u0) ERR-EMPTY-STRING)
        (asserts! (> (len product-category) u0) ERR-EMPTY-STRING)
        (asserts! (get active manufacturer-data) ERR-NOT-AUTHORIZED)

        ;; Mint NFT for the report
        (try! (nft-mint? safety-report new-report-id caller))

        ;; Store report data
        (map-set safety-reports new-report-id
            {
                manufacturer: caller,
                product-name: product-name,
                product-category: product-category,
                report-hash: report-hash,
                submission-timestamp: stacks-block-height,
                compliance-status: STATUS-PENDING,
                compliance-score: u0,
                verified: false,
                verification-timestamp: u0
            }
        )

        ;; Update manufacturer stats
        (map-set registered-manufacturers caller
            (merge manufacturer-data {
                total-reports: (+ (get total-reports manufacturer-data) u1)
            })
        )

        ;; Update counter
        (var-set report-id-counter new-report-id)

        (ok new-report-id)
    )
)

;; Oracle function to verify compliance
(define-public (verify-compliance
    (report-id uint)
    (compliance-score uint)
    (notes-hash (buff 32)))
    (let
        (
            (report (unwrap! (map-get? safety-reports report-id) ERR-REPORT-NOT-FOUND))
            (manufacturer (get manufacturer report))
            (manufacturer-data (unwrap! (map-get? registered-manufacturers manufacturer) ERR-MANUFACTURER-NOT-REGISTERED))
            (new-status (get-compliance-status compliance-score))
        )
        ;; Verify oracle authorization
        (asserts! (is-oracle) ERR-NOT-AUTHORIZED)
        (asserts! (not (get verified report)) ERR-ALREADY-VERIFIED)
        (asserts! (<= compliance-score u100) ERR-INVALID-COMPLIANCE-SCORE)

        ;; Update report with verification
        (map-set safety-reports report-id
            (merge report {
                compliance-status: new-status,
                compliance-score: compliance-score,
                verified: true,
                verification-timestamp: stacks-block-height
            })
        )

        ;; Store oracle verification record
        (map-set oracle-verifications report-id
            {
                oracle: tx-sender,
                verification-timestamp: stacks-block-height,
                compliance-score: compliance-score,
                notes-hash: notes-hash
            }
        )

        ;; Update manufacturer compliant reports count if compliant
        (if (is-eq new-status STATUS-COMPLIANT)
            (map-set registered-manufacturers manufacturer
                (merge manufacturer-data {
                    compliant-reports: (+ (get compliant-reports manufacturer-data) u1)
                })
            )
            true
        )

        (ok new-status)
    )
)

;; Transfer safety report NFT
(define-public (transfer-report (report-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (try! (nft-transfer? safety-report report-id sender recipient))
        ;; Update manufacturer in report data
        (match (map-get? safety-reports report-id)
            report (begin
                (map-set safety-reports report-id
                    (merge report { manufacturer: recipient })
                )
                (ok true)
            )
            ERR-REPORT-NOT-FOUND
        )
    )
)

;; Deactivate manufacturer (owner only)
(define-public (deactivate-manufacturer (manufacturer principal))
    (let
        (
            (manufacturer-data (unwrap! (map-get? registered-manufacturers manufacturer) ERR-MANUFACTURER-NOT-REGISTERED))
        )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set registered-manufacturers manufacturer
            (merge manufacturer-data { active: false })
        )
        (ok true)
    )
)

;; Reactivate manufacturer (owner only)
(define-public (reactivate-manufacturer (manufacturer principal))
    (let
        (
            (manufacturer-data (unwrap! (map-get? registered-manufacturers manufacturer) ERR-MANUFACTURER-NOT-REGISTERED))
        )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set registered-manufacturers manufacturer
            (merge manufacturer-data { active: true })
        )
        (ok true)
    )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get safety report details
(define-read-only (get-safety-report (report-id uint))
    (map-get? safety-reports report-id)
)

;; Get manufacturer details
(define-read-only (get-manufacturer (manufacturer principal))
    (map-get? registered-manufacturers manufacturer)
)

;; Get oracle verification details
(define-read-only (get-oracle-verification (report-id uint))
    (map-get? oracle-verifications report-id)
)

;; Get current report ID counter
(define-read-only (get-report-count)
    (var-get report-id-counter)
)

;; Check if a report is compliant
(define-read-only (is-report-compliant (report-id uint))
    (match (map-get? safety-reports report-id)
        report (is-eq (get compliance-status report) STATUS-COMPLIANT)
        false
    )
)

;; Get compliance status name
(define-read-only (get-compliance-status-name (status uint))
    (if (is-eq status STATUS-PENDING)
        "PENDING"
        (if (is-eq status STATUS-COMPLIANT)
            "COMPLIANT"
            (if (is-eq status STATUS-NON-COMPLIANT)
                "NON_COMPLIANT"
                (if (is-eq status STATUS-REQUIRES-REVIEW)
                    "REQUIRES_REVIEW"
                    "UNKNOWN"
                )
            )
        )
    )
)

;; Get manufacturer compliance rate (percentage)
(define-read-only (get-manufacturer-compliance-rate (manufacturer principal))
    (match (map-get? registered-manufacturers manufacturer)
        data (if (> (get total-reports data) u0)
            (some (/ (* (get compliant-reports data) u100) (get total-reports data)))
            (some u0)
        )
        none
    )
)

;; Get current oracle address
(define-read-only (get-oracle)
    (var-get oracle-address)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if manufacturer is registered and active
(define-read-only (is-manufacturer-active (manufacturer principal))
    (match (map-get? registered-manufacturers manufacturer)
        data (get active data)
        false
    )
)

;; Get report owner (NFT owner)
(define-read-only (get-report-owner (report-id uint))
    (nft-get-owner? safety-report report-id)
)

;; Get compliance threshold
(define-read-only (get-compliance-threshold)
    COMPLIANCE-THRESHOLD
)
