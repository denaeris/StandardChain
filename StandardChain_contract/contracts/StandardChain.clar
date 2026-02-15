;; StandardChain - Technical Standardization Voting Protocol
;; A stake-weighted consensus mechanism for specification adoption and industry methodology coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-closed (err u103))
(define-constant err-invalid-proposal (err u104))
(define-constant err-insufficient-stake (err u105))
(define-constant err-unauthorized (err u106))

;; Minimum stake required to create a proposal (1000 micro-STX)
(define-constant min-proposal-stake u1000)

;; Proposal statuses
(define-constant status-active u1)
(define-constant status-passed u2)
(define-constant status-rejected u3)
(define-constant status-expired u4)

;; Data Variables
(define-data-var proposal-nonce uint u0)
(define-data-var voting-period uint u1440) ;; blocks (~10 days at 10min/block)
(define-data-var approval-threshold uint u6000) ;; 60% in basis points (out of 10000)

;; Data Maps

;; Proposal structure
(define-map proposals
  { proposal-id: uint }
  {
    title: (string-ascii 256),
    description: (string-utf8 1024),
    specification-url: (string-ascii 256),
    proposer: principal,
    start-block: uint,
    end-block: uint,
    status: uint,
    votes-for: uint,
    votes-against: uint,
    total-stake: uint,
    category: (string-ascii 64)
  }
)

;; Track individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    stake: uint,
    support: bool,
    stacks-block-height: uint
  }
)

;; Track user stakes for voting power
(define-map user-stakes
  { user: principal }
  { amount: uint, last-update: uint }
)

;; Track adopted standards
(define-map adopted-standards
  { standard-id: uint }
  {
    proposal-id: uint,
    adoption-block: uint,
    version: (string-ascii 32)
  }
)

;; Read-only functions

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-user-stake (user principal))
  (default-to { amount: u0, last-update: u0 }
    (map-get? user-stakes { user: user }))
)

(define-read-only (get-proposal-count)
  (var-get proposal-nonce)
)

(define-read-only (get-voting-period)
  (var-get voting-period)
)

(define-read-only (get-approval-threshold)
  (var-get approval-threshold)
)

(define-read-only (calculate-approval-rate (proposal-id uint))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) (err err-not-found)))
    (votes-for (get votes-for proposal))
    (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
  )
    (if (is-eq total-votes u0)
      (ok u0)
      (ok (/ (* votes-for u10000) total-votes))
    )
  )
)

(define-read-only (is-proposal-active (proposal-id uint))
  (match (get-proposal proposal-id)
    proposal (is-eq (get status proposal) status-active)
    false
  )
)

(define-read-only (get-adopted-standard (standard-id uint))
  (map-get? adopted-standards { standard-id: standard-id })
)

;; Public functions

;; Stake tokens for voting power
(define-public (stake-tokens (amount uint))
  (let (
    (current-stake (get amount (get-user-stake tx-sender)))
    (new-stake (+ current-stake amount))
  )
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set user-stakes
      { user: tx-sender }
      { amount: new-stake, last-update: stacks-block-height }
    )
    (ok new-stake)
  )
)

;; Unstake tokens
(define-public (unstake-tokens (amount uint))
  (let (
    (current-stake (get amount (get-user-stake tx-sender)))
  )
    (asserts! (>= current-stake amount) err-insufficient-stake)
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (map-set user-stakes
      { user: tx-sender }
      { amount: (- current-stake amount), last-update: stacks-block-height }
    )
    (ok (- current-stake amount))
  )
)

;; Create a new standardization proposal
(define-public (create-proposal
  (title (string-ascii 256))
  (description (string-utf8 1024))
  (specification-url (string-ascii 256))
  (category (string-ascii 64)))
  (let (
    (proposal-id (+ (var-get proposal-nonce) u1))
    (user-stake (get amount (get-user-stake tx-sender)))
    (end-block (+ stacks-block-height (var-get voting-period)))
  )
    ;; Ensure proposer has minimum stake
    (asserts! (>= user-stake min-proposal-stake) err-insufficient-stake)

    ;; Create proposal
    (map-set proposals
      { proposal-id: proposal-id }
      {
        title: title,
        description: description,
        specification-url: specification-url,
        proposer: tx-sender,
        start-block: stacks-block-height,
        end-block: end-block,
        status: status-active,
        votes-for: u0,
        votes-against: u0,
        total-stake: u0,
        category: category
      }
    )

    (var-set proposal-nonce proposal-id)
    (ok proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    (user-stake (get amount (get-user-stake tx-sender)))
    (existing-vote (get-vote proposal-id tx-sender))
  )
    ;; Validate voting conditions
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (is-proposal-active proposal-id) err-proposal-closed)
    (asserts! (> user-stake u0) err-insufficient-stake)

    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      {
        stake: user-stake,
        support: support,
        stacks-block-height: stacks-block-height
      }
    )

    ;; Update proposal vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if support
          (+ (get votes-for proposal) user-stake)
          (get votes-for proposal)),
        votes-against: (if support
          (get votes-against proposal)
          (+ (get votes-against proposal) user-stake)),
        total-stake: (+ (get total-stake proposal) user-stake)
      })
    )

    (ok true)
  )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    (approval-rate (unwrap! (calculate-approval-rate proposal-id) err-invalid-proposal))
    (threshold (var-get approval-threshold))
  )
    ;; Ensure voting period has ended
    (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-closed)
    (asserts! (is-eq (get status proposal) status-active) err-invalid-proposal)

    ;; Determine outcome
    (let (
      (new-status (if (>= approval-rate threshold) status-passed status-rejected))
    )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: new-status })
      )

      ;; If passed, adopt as standard
      (if (is-eq new-status status-passed)
        (begin
          (map-set adopted-standards
            { standard-id: proposal-id }
            {
              proposal-id: proposal-id,
              adoption-block: stacks-block-height,
              version: "1.0"
            }
          )
          (ok { status: new-status, adopted: true })
        )
        (ok { status: new-status, adopted: false })
      )
    )
  )
)

;; Admin function to update voting period
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set voting-period new-period)
    (ok true)
  )
)

;; Admin function to update approval threshold
(define-public (set-approval-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-threshold u10000) err-invalid-proposal)
    (var-set approval-threshold new-threshold)
    (ok true)
  )
)

;; Cancel a proposal (only by proposer or admin)
(define-public (cancel-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
  )
    (asserts!
      (or
        (is-eq tx-sender (get proposer proposal))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    (asserts! (is-eq (get status proposal) status-active) err-invalid-proposal)

    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: status-rejected })
    )
    (ok true)
  )
)
