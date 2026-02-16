;; title: RecognitionDAO
;; version: 1.0.0
;; summary: Learner achievement voting contract with reputation-weighted scoring
;; description: This contract enables transparent subsidy distribution and student recognition
;;              through peer evaluation with reputation-weighted voting mechanisms.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-closed (err u106))
(define-constant err-invalid-reputation (err u107))
(define-constant err-unauthorized (err u108))

;; data vars
;;
(define-data-var total-subsidies-distributed uint u0)
(define-data-var achievement-counter uint u0)
(define-data-var min-reputation-to-vote uint u10)

;; data maps
;;

;; Map to store learner reputation scores
(define-map learner-reputation
    principal
    {
        reputation-score: uint,
        achievements-count: uint,
        total-votes-cast: uint,
        member-since: uint
    }
)

;; Map to store achievement proposals
(define-map achievements
    uint ;; achievement-id
    {
        learner: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        subsidy-amount: uint,
        votes-for: uint,
        votes-against: uint,
        total-weighted-votes: uint,
        status: (string-ascii 20), ;; "active", "approved", "rejected", "distributed"
        created-at: uint,
        voting-ends-at: uint
    }
)

;; Map to track individual votes on achievements
(define-map achievement-votes
    {achievement-id: uint, voter: principal}
    {
        vote: bool, ;; true = for, false = against
        weight: uint,
        voted-at: uint
    }
)

;; Map to store subsidy pool
(define-data-var subsidy-pool uint u0)

;; public functions
;;

;; Register a new learner in the system
(define-public (register-learner)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? learner-reputation caller)) err-already-exists)
        (ok (map-set learner-reputation caller {
            reputation-score: u10,
            achievements-count: u0,
            total-votes-cast: u0,
            member-since: stacks-block-height
        }))
    )
)

;; Submit an achievement for voting
(define-public (submit-achievement (title (string-ascii 100)) (description (string-utf8 500)) (subsidy-amount uint))
    (let
        (
            (achievement-id (+ (var-get achievement-counter) u1))
            (caller tx-sender)
            (learner-data (unwrap! (map-get? learner-reputation caller) err-not-found))
        )
        (asserts! (> subsidy-amount u0) err-invalid-amount)
        (var-set achievement-counter achievement-id)
        (ok (map-set achievements achievement-id {
            learner: caller,
            title: title,
            description: description,
            subsidy-amount: subsidy-amount,
            votes-for: u0,
            votes-against: u0,
            total-weighted-votes: u0,
            status: "active",
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height u144) ;; approximately 24 hours (144 blocks)
        }))
    )
)

;; Vote on an achievement (reputation-weighted)
(define-public (vote-on-achievement (achievement-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (achievement (unwrap! (map-get? achievements achievement-id) err-not-found))
            (voter-data (unwrap! (map-get? learner-reputation caller) err-not-found))
            (reputation (get reputation-score voter-data))
            (vote-weight reputation)
        )
        ;; Validation checks
        (asserts! (>= reputation (var-get min-reputation-to-vote)) err-invalid-reputation)
        (asserts! (is-eq (get status achievement) "active") err-voting-closed)
        (asserts! (<= stacks-block-height (get voting-ends-at achievement)) err-voting-closed)
        (asserts! (is-none (map-get? achievement-votes {achievement-id: achievement-id, voter: caller})) err-already-voted)

        ;; Record the vote
        (map-set achievement-votes
            {achievement-id: achievement-id, voter: caller}
            {
                vote: vote-for,
                weight: vote-weight,
                voted-at: stacks-block-height
            }
        )

        ;; Update achievement vote counts
        (map-set achievements achievement-id
            (merge achievement {
                votes-for: (if vote-for (+ (get votes-for achievement) u1) (get votes-for achievement)),
                votes-against: (if vote-for (get votes-against achievement) (+ (get votes-against achievement) u1)),
                total-weighted-votes: (+ (get total-weighted-votes achievement) vote-weight)
            })
        )

        ;; Update voter's vote count
        (map-set learner-reputation caller
            (merge voter-data {
                total-votes-cast: (+ (get total-votes-cast voter-data) u1)
            })
        )

        (ok true)
    )
)

;; Finalize voting and determine outcome
(define-public (finalize-achievement (achievement-id uint))
    (let
        (
            (achievement (unwrap! (map-get? achievements achievement-id) err-not-found))
            (votes-for (get votes-for achievement))
            (votes-against (get votes-against achievement))
            (approval-threshold (* (+ votes-for votes-against) u60)) ;; 60% approval needed
            (votes-for-pct (* votes-for u100))
        )
        ;; Check voting has ended
        (asserts! (> stacks-block-height (get voting-ends-at achievement)) err-voting-closed)
        (asserts! (is-eq (get status achievement) "active") err-voting-closed)

        ;; Determine outcome
        (if (>= votes-for-pct approval-threshold)
            (begin
                (map-set achievements achievement-id (merge achievement {status: "approved"}))
                ;; Increase learner reputation
                (match (map-get? learner-reputation (get learner achievement))
                    learner-data
                    (map-set learner-reputation (get learner achievement)
                        (merge learner-data {
                            reputation-score: (+ (get reputation-score learner-data) u5),
                            achievements-count: (+ (get achievements-count learner-data) u1)
                        })
                    )
                    false
                )
                (ok "approved")
            )
            (begin
                (map-set achievements achievement-id (merge achievement {status: "rejected"}))
                (ok "rejected")
            )
        )
    )
)

;; Distribute subsidy for approved achievement
(define-public (distribute-subsidy (achievement-id uint))
    (let
        (
            (achievement (unwrap! (map-get? achievements achievement-id) err-not-found))
            (subsidy-amount (get subsidy-amount achievement))
            (learner (get learner achievement))
        )
        ;; Validation
        (asserts! (is-eq (get status achievement) "approved") err-unauthorized)
        (asserts! (<= subsidy-amount (var-get subsidy-pool)) err-insufficient-funds)

        ;; Transfer subsidy
        (try! (stx-transfer? subsidy-amount (as-contract tx-sender) learner))

        ;; Update state
        (var-set subsidy-pool (- (var-get subsidy-pool) subsidy-amount))
        (var-set total-subsidies-distributed (+ (var-get total-subsidies-distributed) subsidy-amount))
        (map-set achievements achievement-id (merge achievement {status: "distributed"}))

        (ok true)
    )
)

;; Add funds to the subsidy pool (owner or donors)
(define-public (fund-subsidy-pool (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set subsidy-pool (+ (var-get subsidy-pool) amount))
        (ok true)
    )
)

;; Owner function to update minimum reputation required to vote
(define-public (set-min-reputation (new-min uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-reputation-to-vote new-min)
        (ok true)
    )
)

;; read only functions
;;

;; Get learner reputation data
(define-read-only (get-learner-reputation (learner principal))
    (map-get? learner-reputation learner)
)

;; Get achievement details
(define-read-only (get-achievement (achievement-id uint))
    (map-get? achievements achievement-id)
)

;; Get vote details
(define-read-only (get-vote (achievement-id uint) (voter principal))
    (map-get? achievement-votes {achievement-id: achievement-id, voter: voter})
)

;; Get subsidy pool balance
(define-read-only (get-subsidy-pool)
    (ok (var-get subsidy-pool))
)

;; Get total subsidies distributed
(define-read-only (get-total-distributed)
    (ok (var-get total-subsidies-distributed))
)

;; Get current achievement counter
(define-read-only (get-achievement-counter)
    (ok (var-get achievement-counter))
)

;; Get minimum reputation required to vote
(define-read-only (get-min-reputation-to-vote)
    (ok (var-get min-reputation-to-vote))
)

;; Check if voting is still active for an achievement
(define-read-only (is-voting-active (achievement-id uint))
    (match (map-get? achievements achievement-id)
        achievement
        (ok (and
            (is-eq (get status achievement) "active")
            (<= stacks-block-height (get voting-ends-at achievement))
        ))
        err-not-found
    )
)

;; private functions
;;
