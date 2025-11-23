;; title: InfluencerScore
;; version: 1.0.0
;; summary: Influencer authenticity reputation oracle
;; description: Tracks follower genuineness, engagement metrics, and sponsored content transparency using on-chain verification

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-not-authorized (err u104))
(define-constant err-invalid-parameter (err u105))

;; data vars
(define-data-var oracle-fee uint u1000000) ;; Fee in microSTX for oracle verification

;; data maps

;; Main influencer profile storage
(define-map influencer-profiles
    principal
    {
        follower-genuineness-score: uint,     ;; Score 0-100 for authentic followers
        engagement-rate: uint,                 ;; Engagement rate (0-10000 = 0-100.00%)
        sponsored-content-disclosed: uint,     ;; Count of properly disclosed sponsored posts
        total-sponsored-content: uint,         ;; Total sponsored posts
        transparency-score: uint,              ;; Score 0-100 for disclosure transparency
        last-updated: uint,                    ;; Block height of last update
        verified: bool,                        ;; Oracle verification status
        total-followers: uint,                 ;; Total follower count
        authentic-followers: uint              ;; Estimated authentic follower count
    }
)

;; Oracle verifiers - authorized addresses that can update scores
(define-map authorized-oracles principal bool)

;; Verification history for audit trail
(define-map verification-history
    { influencer: principal, verification-id: uint }
    {
        verifier: principal,
        block-height: uint,
        follower-genuineness: uint,
        engagement-rate: uint,
        transparency-score: uint,
        notes: (string-ascii 256)
    }
)

;; Track verification count per influencer
(define-map verification-count principal uint)

;; Sponsored content registry
(define-map sponsored-content
    { influencer: principal, content-id: uint }
    {
        disclosed: bool,
        verification-date: uint,
        platform: (string-ascii 50),
        verifier: principal
    }
)

;; Track sponsored content count per influencer
(define-map content-count principal uint)

;; public functions

;; Register a new influencer profile
(define-public (register-influencer (total-followers uint))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? influencer-profiles caller)) err-already-exists)
        (asserts! (> total-followers u0) err-invalid-parameter)
        (ok (map-set influencer-profiles caller {
            follower-genuineness-score: u0,
            engagement-rate: u0,
            sponsored-content-disclosed: u0,
            total-sponsored-content: u0,
            transparency-score: u0,
            last-updated: stacks-block-height,
            verified: false,
            total-followers: total-followers,
            authentic-followers: u0
        }))
    )
)

;; Update influencer metrics (oracle only)
(define-public (update-influencer-score
    (influencer principal)
    (follower-genuineness uint)
    (engagement-rate uint)
    (transparency-score uint)
    (total-followers uint)
    (authentic-followers uint)
    (notes (string-ascii 256)))
    (let
        (
            (profile (unwrap! (map-get? influencer-profiles influencer) err-not-found))
            (verification-id (default-to u0 (map-get? verification-count influencer)))
        )
        (asserts! (is-authorized-oracle tx-sender) err-not-authorized)
        (asserts! (<= follower-genuineness u100) err-invalid-score)
        (asserts! (<= engagement-rate u10000) err-invalid-score)
        (asserts! (<= transparency-score u100) err-invalid-score)
        (asserts! (<= authentic-followers total-followers) err-invalid-parameter)

        ;; Update profile
        (map-set influencer-profiles influencer
            (merge profile {
                follower-genuineness-score: follower-genuineness,
                engagement-rate: engagement-rate,
                transparency-score: transparency-score,
                last-updated: stacks-block-height,
                verified: true,
                total-followers: total-followers,
                authentic-followers: authentic-followers
            })
        )

        ;; Record verification history
        (map-set verification-history
            { influencer: influencer, verification-id: verification-id }
            {
                verifier: tx-sender,
                block-height: stacks-block-height,
                follower-genuineness: follower-genuineness,
                engagement-rate: engagement-rate,
                transparency-score: transparency-score,
                notes: notes
            }
        )

        ;; Increment verification count
        (map-set verification-count influencer (+ verification-id u1))

        (ok true)
    )
)

;; Register sponsored content
(define-public (register-sponsored-content
    (content-id uint)
    (disclosed bool)
    (platform (string-ascii 50)))
    (let
        (
            (caller tx-sender)
            (profile (unwrap! (map-get? influencer-profiles caller) err-not-found))
            (current-count (default-to u0 (map-get? content-count caller)))
        )
        ;; Record sponsored content
        (map-set sponsored-content
            { influencer: caller, content-id: content-id }
            {
                disclosed: disclosed,
                verification-date: stacks-block-height,
                platform: platform,
                verifier: caller
            }
        )

        ;; Update profile counters
        (map-set influencer-profiles caller
            (merge profile {
                total-sponsored-content: (+ (get total-sponsored-content profile) u1),
                sponsored-content-disclosed: (if disclosed
                    (+ (get sponsored-content-disclosed profile) u1)
                    (get sponsored-content-disclosed profile)
                ),
                last-updated: stacks-block-height
            })
        )

        ;; Update content count
        (map-set content-count caller (+ current-count u1))

        (ok true)
    )
)

;; Verify sponsored content disclosure (oracle only)
(define-public (verify-sponsored-content
    (influencer principal)
    (content-id uint)
    (disclosed bool))
    (let
        (
            (content (unwrap! (map-get? sponsored-content { influencer: influencer, content-id: content-id }) err-not-found))
            (profile (unwrap! (map-get? influencer-profiles influencer) err-not-found))
            (was-disclosed (get disclosed content))
        )
        (asserts! (is-authorized-oracle tx-sender) err-not-authorized)

        ;; Update content disclosure status
        (map-set sponsored-content
            { influencer: influencer, content-id: content-id }
            (merge content {
                disclosed: disclosed,
                verifier: tx-sender
            })
        )

        ;; Adjust disclosure counter if status changed
        (if (and (not was-disclosed) disclosed)
            ;; Changed from not disclosed to disclosed
            (map-set influencer-profiles influencer
                (merge profile {
                    sponsored-content-disclosed: (+ (get sponsored-content-disclosed profile) u1)
                })
            )
            (if (and was-disclosed (not disclosed))
                ;; Changed from disclosed to not disclosed
                (map-set influencer-profiles influencer
                    (merge profile {
                        sponsored-content-disclosed: (- (get sponsored-content-disclosed profile) u1)
                    })
                )
                true
            )
        )

        (ok true)
    )
)

;; Add authorized oracle (contract owner only)
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-oracles oracle true))
    )
)

;; Remove authorized oracle (contract owner only)
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete authorized-oracles oracle))
    )
)

;; Update oracle fee (contract owner only)
(define-public (set-oracle-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set oracle-fee new-fee))
    )
)

;; read only functions

;; Get influencer profile
(define-read-only (get-influencer-profile (influencer principal))
    (ok (map-get? influencer-profiles influencer))
)

;; Calculate overall reputation score (weighted average)
(define-read-only (get-reputation-score (influencer principal))
    (let
        (
            (profile (unwrap! (map-get? influencer-profiles influencer) err-not-found))
        )
        (ok {
            overall-score: (/ (+
                (* (get follower-genuineness-score profile) u40)  ;; 40% weight
                (* (/ (get engagement-rate profile) u100) u30)     ;; 30% weight
                (* (get transparency-score profile) u30)            ;; 30% weight
            ) u100),
            follower-genuineness: (get follower-genuineness-score profile),
            engagement: (get engagement-rate profile),
            transparency: (get transparency-score profile),
            verified: (get verified profile)
        })
    )
)

;; Get sponsored content transparency percentage
(define-read-only (get-transparency-percentage (influencer principal))
    (let
        (
            (profile (unwrap! (map-get? influencer-profiles influencer) err-not-found))
            (total (get total-sponsored-content profile))
            (disclosed (get sponsored-content-disclosed profile))
        )
        (if (is-eq total u0)
            (ok u0)
            (ok (/ (* disclosed u10000) total)) ;; Returns percentage * 100 (e.g., 9550 = 95.50%)
        )
    )
)

;; Get verification history
(define-read-only (get-verification (influencer principal) (verification-id uint))
    (ok (map-get? verification-history { influencer: influencer, verification-id: verification-id }))
)

;; Get sponsored content info
(define-read-only (get-sponsored-content (influencer principal) (content-id uint))
    (ok (map-get? sponsored-content { influencer: influencer, content-id: content-id }))
)

;; Check if address is authorized oracle
(define-read-only (is-authorized-oracle (address principal))
    (default-to false (map-get? authorized-oracles address))
)

;; Get current oracle fee
(define-read-only (get-oracle-fee)
    (ok (var-get oracle-fee))
)

;; Get total verification count for influencer
(define-read-only (get-verification-count (influencer principal))
    (ok (default-to u0 (map-get? verification-count influencer)))
)

;; Get total content count for influencer
(define-read-only (get-content-count (influencer principal))
    (ok (default-to u0 (map-get? content-count influencer)))
)

;; Get authentic follower percentage
(define-read-only (get-authentic-follower-percentage (influencer principal))
    (let
        (
            (profile (unwrap! (map-get? influencer-profiles influencer) err-not-found))
            (total (get total-followers profile))
            (authentic (get authentic-followers profile))
        )
        (if (is-eq total u0)
            (ok u0)
            (ok (/ (* authentic u10000) total)) ;; Returns percentage * 100 (e.g., 8500 = 85.00%)
        )
    )
)
