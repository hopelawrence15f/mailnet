;; MailNet - Blockchain Postal System Smart Contract
;; A decentralized postal service that tokenizes postage and delivery

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-weight (err u106))
(define-constant err-invalid-service-type (err u107))

;; Service type multipliers (scaled by 100 for precision)
(define-constant standard-multiplier u100)
(define-constant express-multiplier u150)
(define-constant priority-multiplier u200)

;; Base pricing (per gram, scaled by 100)
(define-constant base-price-per-gram u10)

;; Data Variables
(define-data-var next-mail-id uint u1)
(define-data-var total-postage-supply uint u0)
(define-data-var contract-revenue uint u0)

;; Data Maps

;; Mail items tracking
(define-map mail-items
    { mail-id: uint }
    {
        sender: principal,
        recipient: principal,
        weight-grams: uint,
        service-type: (string-ascii 20),
        postage-paid: uint,
        status: (string-ascii 20),
        postal-office: (optional principal),
        created-at: uint,
        delivered-at: (optional uint)
    }
)

;; Postal offices registry
(define-map postal-offices
    { office-id: principal }
    {
        name: (string-ascii 100),
        location: (string-ascii 200),
        service-fee: uint,
        active: bool,
        registered-at: uint,
        total-deliveries: uint
    }
)

;; User postage token balances
(define-map postage-balances
    { user: principal }
    { balance: uint }
)

;; Delivery history for tracking
(define-map delivery-updates
    { mail-id: uint, update-id: uint }
    {
        status: (string-ascii 20),
        updated-by: principal,
        timestamp: uint,
        location: (string-ascii 200)
    }
)

;; Track update counts per mail item
(define-map mail-update-counts
    { mail-id: uint }
    { count: uint }
)

;; Service type validation
(define-private (is-valid-service-type (service-type (string-ascii 20)))
    (or 
        (is-eq service-type "standard")
        (or 
            (is-eq service-type "express")
            (is-eq service-type "priority")
        )
    )
)

;; Get service type multiplier
(define-private (get-service-multiplier (service-type (string-ascii 20)))
    (if (is-eq service-type "standard")
        standard-multiplier
        (if (is-eq service-type "express")
            express-multiplier
            (if (is-eq service-type "priority")
                priority-multiplier
                standard-multiplier
            )
        )
    )
)

;; Calculate postage cost
(define-private (calculate-postage-cost (weight-grams uint) (service-type (string-ascii 20)))
    (let (
        (multiplier (get-service-multiplier service-type))
        (base-cost (* weight-grams base-price-per-gram))
    )
        (/ (* base-cost multiplier) u100)
    )
)

;; Get postage balance for user
(define-read-only (get-postage-balance (user principal))
    (default-to u0 (get balance (map-get? postage-balances { user: user })))
)

;; Get mail item details
(define-read-only (get-mail-item (mail-id uint))
    (map-get? mail-items { mail-id: mail-id })
)

;; Get postal office details
(define-read-only (get-postal-office (office-id principal))
    (map-get? postal-offices { office-id: office-id })
)

;; Get delivery update
(define-read-only (get-delivery-update (mail-id uint) (update-id uint))
    (map-get? delivery-updates { mail-id: mail-id, update-id: update-id })
)

;; Get mail update count
(define-read-only (get-mail-update-count (mail-id uint))
    (default-to u0 (get count (map-get? mail-update-counts { mail-id: mail-id })))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        next-mail-id: (var-get next-mail-id),
        total-postage-supply: (var-get total-postage-supply),
        contract-revenue: (var-get contract-revenue)
    }
)

;; Purchase postage tokens
(define-public (purchase-postage (amount uint))
    (let (
        (current-balance (get-postage-balance tx-sender))
        (new-balance (+ current-balance amount))
    )
        ;; Transfer STX to contract (amount in microSTX)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update user balance
        (map-set postage-balances
            { user: tx-sender }
            { balance: new-balance }
        )
        
        ;; Update total supply
        (var-set total-postage-supply (+ (var-get total-postage-supply) amount))
        
        (ok { purchased: amount, new-balance: new-balance })
    )
)

;; Register a postal office
(define-public (register-postal-office 
    (name (string-ascii 100)) 
    (location (string-ascii 200)) 
    (service-fee uint))
    (begin
        ;; Check if office already exists
        (asserts! (is-none (map-get? postal-offices { office-id: tx-sender })) err-already-exists)
        
        ;; Register the postal office
        (map-set postal-offices
            { office-id: tx-sender }
            {
                name: name,
                location: location,
                service-fee: service-fee,
                active: true,
                registered-at: stacks-block-height,
                total-deliveries: u0
            }
        )
        
        (ok { office-id: tx-sender, registered: true })
    )
)

;; Create a new mail item
(define-public (create-mail-item 
    (recipient principal) 
    (weight-grams uint) 
    (service-type (string-ascii 20)) 
    (postage-amount uint))
    (let (
        (mail-id (var-get next-mail-id))
        (required-postage (calculate-postage-cost weight-grams service-type))
        (sender-balance (get-postage-balance tx-sender))
    )
        ;; Validate inputs
        (asserts! (> weight-grams u0) err-invalid-weight)
        (asserts! (is-valid-service-type service-type) err-invalid-service-type)
        (asserts! (>= postage-amount required-postage) err-insufficient-funds)
        (asserts! (>= sender-balance postage-amount) err-insufficient-funds)
        
        ;; Deduct postage from sender
        (map-set postage-balances
            { user: tx-sender }
            { balance: (- sender-balance postage-amount) }
        )
        
        ;; Create mail item
        (map-set mail-items
            { mail-id: mail-id }
            {
                sender: tx-sender,
                recipient: recipient,
                weight-grams: weight-grams,
                service-type: service-type,
                postage-paid: postage-amount,
                status: "pending",
                postal-office: none,
                created-at: stacks-block-height,
                delivered-at: none
            }
        )
        
        ;; Initialize update count
        (map-set mail-update-counts
            { mail-id: mail-id }
            { count: u0 }
        )
        
        ;; Increment next mail ID
        (var-set next-mail-id (+ mail-id u1))
        
        ;; Add to contract revenue
        (var-set contract-revenue (+ (var-get contract-revenue) postage-amount))
        
        (ok { mail-id: mail-id, required-postage: required-postage })
    )
)

;; Update delivery status (only postal offices)
(define-public (update-delivery-status 
    (mail-id uint) 
    (new-status (string-ascii 20)) 
    (location (string-ascii 200)))
    (let (
        (mail-item (unwrap! (map-get? mail-items { mail-id: mail-id }) err-not-found))
        (postal-office (unwrap! (map-get? postal-offices { office-id: tx-sender }) err-unauthorized))
        (update-count (get-mail-update-count mail-id))
        (new-update-id (+ update-count u1))
    )
        ;; Verify postal office is active
        (asserts! (get active postal-office) err-unauthorized)
        
        ;; Assign postal office if not already assigned
        (if (is-none (get postal-office mail-item))
            (map-set mail-items
                { mail-id: mail-id }
                (merge mail-item { postal-office: (some tx-sender) })
            )
            true
        )
        
        ;; Create delivery update
        (map-set delivery-updates
            { mail-id: mail-id, update-id: new-update-id }
            {
                status: new-status,
                updated-by: tx-sender,
                timestamp: stacks-block-height,
                location: location
            }
        )
        
        ;; Update mail status
        (map-set mail-items
            { mail-id: mail-id }
            (merge mail-item { status: new-status })
        )
        
        ;; Update count
        (map-set mail-update-counts
            { mail-id: mail-id }
            { count: new-update-id }
        )
        
        (ok { mail-id: mail-id, status: new-status, update-id: new-update-id })
    )
)

;; Confirm delivery (final step)
(define-public (confirm-delivery (mail-id uint) (recipient-signature (optional (buff 65))))
    (let (
        (mail-item (unwrap! (map-get? mail-items { mail-id: mail-id }) err-not-found))
        (postal-office-principal (unwrap! (get postal-office mail-item) err-unauthorized))
        (postal-office (unwrap! (map-get? postal-offices { office-id: postal-office-principal }) err-not-found))
    )
        ;; Only the assigned postal office can confirm delivery
        (asserts! (is-eq tx-sender postal-office-principal) err-unauthorized)
        
        ;; Mark as delivered
        (map-set mail-items
            { mail-id: mail-id }
            (merge mail-item { 
                status: "delivered", 
                delivered-at: (some stacks-block-height)
            })
        )
        
        ;; Update postal office delivery count
        (map-set postal-offices
            { office-id: postal-office-principal }
            (merge postal-office { 
                total-deliveries: (+ (get total-deliveries postal-office) u1)
            })
        )
        
        ;; Create final delivery update
        (let (
            (update-count (get-mail-update-count mail-id))
            (new-update-id (+ update-count u1))
        )
            (map-set delivery-updates
                { mail-id: mail-id, update-id: new-update-id }
                {
                    status: "delivered",
                    updated-by: tx-sender,
                    timestamp: stacks-block-height,
                    location: "delivered"
                }
            )
            
            (map-set mail-update-counts
                { mail-id: mail-id }
                { count: new-update-id }
            )
        )
        
        (ok { mail-id: mail-id, delivered-at: stacks-block-height })
    )
)

;; Deactivate postal office (owner only)
(define-public (deactivate-postal-office (office-id principal))
    (let (
        (postal-office (unwrap! (map-get? postal-offices { office-id: office-id }) err-not-found))
    )
        ;; Only contract owner can deactivate
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        ;; Deactivate office
        (map-set postal-offices
            { office-id: office-id }
            (merge postal-office { active: false })
        )
        
        (ok { office-id: office-id, deactivated: true })
    )
)

;; Emergency withdrawal (owner only)
(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (ok { withdrawn: amount })
    )
)

;; title: postal-system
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

