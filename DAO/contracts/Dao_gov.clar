;; STX DAO Governance System
;; Decentralized governance with proposal creation and voting

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u400))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u401))
(define-constant ERR_ALREADY_VOTED (err u402))
(define-constant ERR_VOTING_ENDED (err u403))
(define-constant ERR_INSUFFICIENT_TOKENS (err u404))
(define-constant ERR_PROPOSAL_ACTIVE (err u405))
(define-constant ERR_INVALID_DURATION (err u406))
(define-constant ERR_INVALID_INPUT (err u407))
(define-constant ERR_OVERFLOW (err u408))

;; Governance token balance tracking
(define-map token-balances principal uint)
(define-map delegated-votes principal principal)

;; Proposal structure
(define-map proposals uint {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    quorum-required: uint
})

;; Vote tracking
(define-map votes { proposal-id: uint, voter: principal } {
    vote: bool,
    weight: uint,
    block-height: uint
})

;; Governance parameters
(define-data-var next-proposal-id uint u1)
(define-data-var min-proposal-threshold uint u1000000) ;; 1M tokens to propose
(define-data-var voting-duration uint u1440) ;; ~10 days in blocks
(define-data-var quorum-percentage uint u2000) ;; 20% in basis points
(define-data-var total-supply uint u100000000) ;; 100M tokens

;; Mint governance tokens (simplified for demo)
(define-public (mint-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_DURATION)
        (asserts! (<= amount u50000000) ERR_INVALID_DURATION) ;; Max 50M tokens per mint
        (let ((current-balance (default-to u0 (map-get? token-balances recipient)))
              (new-balance (+ current-balance amount)))
            ;; Check for overflow
            (asserts! (>= new-balance current-balance) ERR_INVALID_DURATION)
            (map-set token-balances recipient new-balance)
            (ok amount)
        )
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let ((proposer tx-sender)
          (proposal-id (var-get next-proposal-id))
          (proposer-balance (default-to u0 (map-get? token-balances proposer)))
          (start-block (+ stacks-block-height u144)) ;; 1 day delay
          (end-block (+ start-block (var-get voting-duration)))
          (quorum-required (/ (* (var-get total-supply) (var-get quorum-percentage)) u10000)))
        
        ;; Input validation
        (asserts! (> (len title) u0) ERR_INVALID_DURATION)
        (asserts! (> (len description) u0) ERR_INVALID_DURATION)
        (asserts! (>= proposer-balance (var-get min-proposal-threshold)) ERR_INSUFFICIENT_TOKENS)
        
        (map-set proposals proposal-id {
            title: title,
            description: description,
            proposer: proposer,
            start-block: start-block,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            executed: false,
            quorum-required: quorum-required
        })
        
        (var-set next-proposal-id (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let ((voter tx-sender)
          (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
          (voter-balance (get-voting-power voter))
          (existing-vote (map-get? votes { proposal-id: proposal-id, voter: voter })))
        
        (asserts! (>= stacks-block-height (get start-block proposal)) ERR_VOTING_ENDED)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR_VOTING_ENDED)
        (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)
        (asserts! (> voter-balance u0) ERR_INSUFFICIENT_TOKENS)
        
        ;; Record vote
        (map-set votes { proposal-id: proposal-id, voter: voter } {
            vote: support,
            weight: voter-balance,
            block-height: stacks-block-height
        })
        
        ;; Update proposal vote counts
        (if support
            (map-set proposals proposal-id 
                (merge proposal { votes-for: (+ (get votes-for proposal) voter-balance) }))
            (map-set proposals proposal-id 
                (merge proposal { votes-against: (+ (get votes-against proposal) voter-balance) }))
        )
        
        (ok voter-balance)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
          (total-votes (+ (get votes-for proposal) (get votes-against proposal))))
        
        (asserts! (> stacks-block-height (get end-block proposal)) ERR_PROPOSAL_ACTIVE)
        (asserts! (not (get executed proposal)) ERR_PROPOSAL_ACTIVE)
        (asserts! (>= total-votes (get quorum-required proposal)) ERR_INSUFFICIENT_TOKENS)
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR_UNAUTHORIZED)
        
        ;; Mark as executed
        (map-set proposals proposal-id (merge proposal { executed: true }))
        
        ;; Execute proposal logic would go here
        ;; For demo purposes, we just mark it as executed
        
        (ok true)
    )
)

;; Delegate voting power
(define-public (delegate-votes (delegate principal))
    (begin
        ;; Cannot delegate to self
        (asserts! (not (is-eq tx-sender delegate)) ERR_INVALID_DURATION)
        ;; Delegate must have some tokens or be a known participant
        (map-set delegated-votes tx-sender delegate)
        (ok delegate)
    )
)

;; Remove delegation
(define-public (undelegate-votes)
    (begin
        (map-delete delegated-votes tx-sender)
        (ok true)
    )
)

;; Get voting power (including delegated votes)
(define-private (get-voting-power (voter principal))
    (let ((direct-balance (default-to u0 (map-get? token-balances voter))))
        ;; Simplified - in practice would need to calculate delegated votes
        direct-balance
    )
)

;; Update governance parameters (admin only)
(define-public (update-min-proposal-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> new-threshold u0) ERR_INVALID_DURATION)
        (asserts! (<= new-threshold u10000000) ERR_INVALID_DURATION) ;; Max 10M tokens
        (var-set min-proposal-threshold new-threshold)
        (ok new-threshold)
    )
)

(define-public (update-voting-duration (new-duration uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> new-duration u0) ERR_INVALID_DURATION)
        (var-set voting-duration new-duration)
        (ok new-duration)
    )
)

(define-public (update-quorum-percentage (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (<= new-quorum u5000) ERR_INVALID_DURATION) ;; Max 50%
        (var-set quorum-percentage new-quorum)
        (ok new-quorum)
    )
)

;; Read-only functions
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-token-balance (user principal))
    (default-to u0 (map-get? token-balances user))
)

(define-read-only (get-delegate (user principal))
    (map-get? delegated-votes user)
)

(define-read-only (get-governance-params)
    {
        min-proposal-threshold: (var-get min-proposal-threshold),
        voting-duration: (var-get voting-duration),
        quorum-percentage: (var-get quorum-percentage),
        total-supply: (var-get total-supply)
    }
)


