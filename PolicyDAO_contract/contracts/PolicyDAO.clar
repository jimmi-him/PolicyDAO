;; title: PolicyDAO
;; version: 1.0.0
;; summary: Institutional policy governance with administrative consensus
;; description: A smart contract for managing institutional policies through multi-admin consensus voting

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-admin (err u101))
(define-constant err-already-admin (err u102))
(define-constant err-policy-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-policy-not-active (err u105))
(define-constant err-insufficient-votes (err u106))
(define-constant err-policy-already-executed (err u107))
(define-constant err-invalid-threshold (err u108))

;; data vars
;;
(define-data-var policy-counter uint u0)
(define-data-var admin-count uint u1)
(define-data-var vote-threshold uint u1) ;; Minimum votes needed to pass a policy

;; data maps
;;
;; Track administrators
(define-map administrators principal bool)

;; Policy structure
(define-map policies
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        created-at: uint,
        executed-at: (optional uint),
        vote-count: uint,
        status: (string-ascii 20) ;; "active", "executed", "rejected"
    }
)

;; Track votes by policy and admin
(define-map votes
    { policy-id: uint, admin: principal }
    { vote: bool, voted-at: uint }
)

;; Initialize contract owner as first admin
(map-set administrators contract-owner true)

;; public functions
;;

;; Add a new administrator (owner only)
(define-public (add-administrator (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? administrators new-admin)) err-already-admin)
        (map-set administrators new-admin true)
        (var-set admin-count (+ (var-get admin-count) u1))
        (ok true)
    )
)

;; Remove an administrator (owner only)
(define-public (remove-administrator (admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (is-eq admin contract-owner)) err-owner-only)
        (map-delete administrators admin)
        (var-set admin-count (- (var-get admin-count) u1))
        (ok true)
    )
)

;; Set voting threshold (owner only)
(define-public (set-vote-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (> new-threshold u0) (<= new-threshold (var-get admin-count))) err-invalid-threshold)
        (var-set vote-threshold new-threshold)
        (ok true)
    )
)

;; Propose a new policy (admin only)
(define-public (propose-policy (title (string-ascii 100)) (description (string-utf8 500)))
    (let
        (
            (policy-id (+ (var-get policy-counter) u1))
            (caller tx-sender)
        )
        (asserts! (default-to false (map-get? administrators caller)) err-not-admin)
        (map-set policies policy-id
            {
                proposer: caller,
                title: title,
                description: description,
                created-at: stacks-block-height,
                executed-at: none,
                vote-count: u0,
                status: "active"
            }
        )
        (var-set policy-counter policy-id)
        (ok policy-id)
    )
)

;; Vote on a policy (admin only)
(define-public (vote-on-policy (policy-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
            (vote-key { policy-id: policy-id, admin: caller })
        )
        (asserts! (default-to false (map-get? administrators caller)) err-not-admin)
        (asserts! (is-eq (get status policy) "active") err-policy-not-active)
        (asserts! (is-none (map-get? votes vote-key)) err-already-voted)

        ;; Record the vote
        (map-set votes vote-key { vote: vote-for, voted-at: stacks-block-height })

        ;; Increment vote count if voting in favor
        (if vote-for
            (map-set policies policy-id (merge policy { vote-count: (+ (get vote-count policy) u1) }))
            true
        )
        (ok true)
    )
)

;; Execute a policy if it has reached consensus (admin only)
(define-public (execute-policy (policy-id uint))
    (let
        (
            (caller tx-sender)
            (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
        )
        (asserts! (default-to false (map-get? administrators caller)) err-not-admin)
        (asserts! (is-eq (get status policy) "active") err-policy-not-active)
        (asserts! (>= (get vote-count policy) (var-get vote-threshold)) err-insufficient-votes)

        ;; Mark policy as executed
        (map-set policies policy-id
            (merge policy {
                status: "executed",
                executed-at: (some stacks-block-height)
            })
        )
        (ok true)
    )
)

;; Reject a policy if consensus is not reached (admin only)
(define-public (reject-policy (policy-id uint))
    (let
        (
            (caller tx-sender)
            (policy (unwrap! (map-get? policies policy-id) err-policy-not-found))
        )
        (asserts! (default-to false (map-get? administrators caller)) err-not-admin)
        (asserts! (is-eq (get status policy) "active") err-policy-not-active)

        ;; Mark policy as rejected
        (map-set policies policy-id (merge policy { status: "rejected" }))
        (ok true)
    )
)

;; read only functions
;;

;; Check if an address is an administrator
(define-read-only (is-administrator (admin principal))
    (default-to false (map-get? administrators admin))
)

;; Get policy details
(define-read-only (get-policy (policy-id uint))
    (map-get? policies policy-id)
)

;; Get vote details for a specific admin on a policy
(define-read-only (get-vote (policy-id uint) (admin principal))
    (map-get? votes { policy-id: policy-id, admin: admin })
)

;; Get current policy counter
(define-read-only (get-policy-counter)
    (ok (var-get policy-counter))
)

;; Get total admin count
(define-read-only (get-admin-count)
    (ok (var-get admin-count))
)

;; Get current vote threshold
(define-read-only (get-vote-threshold)
    (ok (var-get vote-threshold))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; private functions
;;
