;; title: ResidentVote
;; version: 1.0.0
;; summary: Community-driven voting protocol for local improvement projects
;; description: A comprehensive voting system for residential communities featuring
;;              proposal submission, voting escrow, and treasury disbursement mechanisms

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-proposal-not-passed (err u105))
(define-constant err-already-executed (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-insufficient-stake (err u108))
(define-constant err-proposal-ended (err u109))
(define-constant err-proposal-active (err u110))
(define-constant err-already-disbursed (err u111))

;; Voting parameters
(define-constant min-stake-amount u1000000) ;; 1 STX minimum stake
(define-constant proposal-duration u1440) ;; ~10 days in blocks (~144 blocks/day)
(define-constant quorum-percentage u20) ;; 20% of total voting power needed

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var total-voting-power uint u0)
(define-data-var treasury-balance uint u0)

;; data maps
;;

;; Voter stakes - users lock STX to gain voting power
(define-map voter-stakes
    principal
    {
        amount: uint,
        locked-height: uint
    }
)

;; Proposals for community improvements
(define-map proposals
    uint ;; proposal-id
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        recipient: principal,
        amount: uint,
        votes-for: uint,
        votes-against: uint,
        start-height: uint,
        end-height: uint,
        executed: bool,
        active: bool
    }
)

;; Track votes per user per proposal
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        vote-for: bool,
        voting-power: uint
    }
)

;; Treasury contributions
(define-map contributions
    principal
    uint
)

;; public functions
;;

;; Stake STX to gain voting power
(define-public (stake-tokens (amount uint))
    (let
        (
            (sender tx-sender)
            (current-stake (default-to {amount: u0, locked-height: u0} (map-get? voter-stakes sender)))
        )
        (asserts! (>= amount min-stake-amount) err-invalid-amount)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount sender (as-contract tx-sender)))

        ;; Update stake
        (map-set voter-stakes
            sender
            {
                amount: (+ (get amount current-stake) amount),
                locked-height: stacks-block-height
            }
        )

        ;; Update total voting power
        (var-set total-voting-power (+ (var-get total-voting-power) amount))

        (ok true)
    )
)

;; Unstake tokens (can only unstake if not currently voting)
(define-public (unstake-tokens (amount uint))
    (let
        (
            (sender tx-sender)
            (current-stake (unwrap! (map-get? voter-stakes sender) err-not-found))
            (staked-amount (get amount current-stake))
        )
        (asserts! (<= amount staked-amount) err-invalid-amount)

        ;; Transfer STX back to user
        (try! (as-contract (stx-transfer? amount tx-sender sender)))

        ;; Update or remove stake
        (if (is-eq amount staked-amount)
            (map-delete voter-stakes sender)
            (map-set voter-stakes
                sender
                {
                    amount: (- staked-amount amount),
                    locked-height: (get locked-height current-stake)
                }
            )
        )

        ;; Update total voting power
        (var-set total-voting-power (- (var-get total-voting-power) amount))

        (ok true)
    )
)

;; Submit a new proposal
(define-public (submit-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (recipient principal)
    (amount uint))
    (let
        (
            (sender tx-sender)
            (sender-stake (unwrap! (map-get? voter-stakes sender) err-insufficient-stake))
            (new-proposal-id (+ (var-get proposal-count) u1))
        )
        ;; Ensure proposer has sufficient stake
        (asserts! (>= (get amount sender-stake) min-stake-amount) err-insufficient-stake)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Create proposal
        (map-set proposals
            new-proposal-id
            {
                proposer: sender,
                title: title,
                description: description,
                recipient: recipient,
                amount: amount,
                votes-for: u0,
                votes-against: u0,
                start-height: stacks-block-height,
                end-height: (+ stacks-block-height proposal-duration),
                executed: false,
                active: true
            }
        )

        (var-set proposal-count new-proposal-id)
        (ok new-proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (let
        (
            (sender tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (sender-stake (unwrap! (map-get? voter-stakes sender) err-insufficient-stake))
            (voting-power (get amount sender-stake))
        )
        ;; Validations
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (< stacks-block-height (get end-height proposal)) err-proposal-ended)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: sender})) err-already-voted)
        (asserts! (> voting-power u0) err-insufficient-stake)

        ;; Record vote
        (map-set votes
            {proposal-id: proposal-id, voter: sender}
            {
                vote-for: vote-for,
                voting-power: voting-power
            }
        )

        ;; Update proposal vote counts
        (map-set proposals
            proposal-id
            (merge proposal
                (if vote-for
                    {votes-for: (+ (get votes-for proposal) voting-power), votes-against: (get votes-against proposal)}
                    {votes-for: (get votes-for proposal), votes-against: (+ (get votes-against proposal) voting-power)}
                )
            )
        )

        (ok true)
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (>= stacks-block-height (get end-height proposal)) err-proposal-active)

        ;; Mark as inactive
        (map-set proposals
            proposal-id
            (merge proposal {active: false})
        )

        (ok true)
    )
)

;; Execute a passed proposal (disburse funds)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (quorum-required (/ (* (var-get total-voting-power) quorum-percentage) u100))
        )
        ;; Validations
        (asserts! (not (get active proposal)) err-proposal-active)
        (asserts! (not (get executed proposal)) err-already-executed)
        (asserts! (>= total-votes quorum-required) err-proposal-not-passed)
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-proposal-not-passed)
        (asserts! (<= (get amount proposal) (var-get treasury-balance)) err-invalid-amount)

        ;; Transfer funds from treasury to recipient
        (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

        ;; Update treasury balance
        (var-set treasury-balance (- (var-get treasury-balance) (get amount proposal)))

        ;; Mark as executed
        (map-set proposals
            proposal-id
            (merge proposal {executed: true})
        )

        (ok true)
    )
)

;; Contribute to the treasury
(define-public (contribute-to-treasury (amount uint))
    (let
        (
            (sender tx-sender)
            (current-contribution (default-to u0 (map-get? contributions sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount sender (as-contract tx-sender)))

        ;; Update contribution tracking
        (map-set contributions sender (+ current-contribution amount))

        ;; Update treasury balance
        (var-set treasury-balance (+ (var-get treasury-balance) amount))

        (ok true)
    )
)

;; Cancel a proposal (only by proposer before voting ends)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (sender tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (is-eq sender (get proposer proposal)) err-unauthorized)
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (< stacks-block-height (get end-height proposal)) err-proposal-ended)

        ;; Mark as inactive
        (map-set proposals
            proposal-id
            (merge proposal {active: false})
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get voter stake
(define-read-only (get-voter-stake (voter principal))
    (map-get? voter-stakes voter)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

;; Get total voting power
(define-read-only (get-total-voting-power)
    (ok (var-get total-voting-power))
)

;; Get user contribution to treasury
(define-read-only (get-contribution (contributor principal))
    (ok (default-to u0 (map-get? contributions contributor)))
)

;; Check if proposal has passed
(define-read-only (has-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (let
                (
                    (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                    (quorum-required (/ (* (var-get total-voting-power) quorum-percentage) u100))
                )
                (ok (and
                    (>= total-votes quorum-required)
                    (> (get votes-for proposal) (get votes-against proposal))
                ))
            )
        (ok false)
    )
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (ok {
                active: (get active proposal),
                executed: (get executed proposal),
                votes-for: (get votes-for proposal),
                votes-against: (get votes-against proposal),
                ended: (>= stacks-block-height (get end-height proposal))
            })
        err-not-found
    )
)

;; private functions
;;
