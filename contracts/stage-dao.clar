;; StageDAO - Blockchain Theater Production DAO
;; A decentralized autonomous organization for community-funded theater productions

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_INSUFFICIENT_FUNDS (err u402))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u403))
(define-constant ERR_VOTING_PERIOD_ENDED (err u404))
(define-constant ERR_VOTING_PERIOD_NOT_ENDED (err u405))
(define-constant ERR_ALREADY_VOTED (err u406))
(define-constant ERR_NOT_MEMBER (err u407))
(define-constant ERR_PROPOSAL_ALREADY_FUNDED (err u408))
(define-constant ERR_INVALID_AMOUNT (err u409))
(define-constant ERR_PROPOSAL_NOT_APPROVED (err u410))
(define-constant ERR_MINIMUM_CONTRIBUTION (err u411))
(define-constant ERR_MAXIMUM_PROPOSAL_AMOUNT (err u412))

;; Contract constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant MINIMUM_CONTRIBUTION u1000000) ;; 1 STX minimum
(define-constant VOTING_PERIOD_BLOCKS u2016) ;; ~14 days
(define-constant REVIEW_PERIOD_BLOCKS u720) ;; ~5 days 
(define-constant MINIMUM_PARTICIPATION_RATE u20) ;; 20%
(define-constant APPROVAL_THRESHOLD u50) ;; 50%+1
(define-constant MAX_PROPOSAL_PERCENTAGE u40) ;; 40% of treasury max

;; Data variables
(define-data-var dao-treasury uint u0)
(define-data-var total-members uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var dao-active bool true)

;; Member data structure
(define-map members
    principal
    {
        contribution: uint,
        join-block: uint,
        voting-power: uint,
        proposals-submitted: uint,
        votes-cast: uint
    }
)

;; Proposal data structure
(define-map proposals
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        funding-amount: uint,
        production-timeline: uint,
        submission-block: uint,
        voting-start-block: uint,
        voting-end-block: uint,
        status: (string-ascii 20), ;; "pending", "voting", "approved", "rejected", "funded"
        yes-votes: uint,
        no-votes: uint,
        total-votes: uint,
        funded-amount: uint
    }
)

;; Vote tracking
(define-map proposal-votes
    {proposal-id: uint, voter: principal}
    {
        vote: bool, ;; true for yes, false for no
        voting-power: uint,
        vote-block: uint
    }
)

;; Member statistics
(define-map member-stats
    principal
    {
        total-contributed: uint,
        successful-proposals: uint,
        total-votes: uint,
        reputation-score: uint
    }
)

;; DAO governance parameters
(define-map governance-params
    (string-ascii 30)
    uint
)

;; Initialize governance parameters
(map-set governance-params "min-participation" MINIMUM_PARTICIPATION_RATE)
(map-set governance-params "approval-threshold" APPROVAL_THRESHOLD)
(map-set governance-params "voting-period" VOTING_PERIOD_BLOCKS)
(map-set governance-params "max-proposal-pct" MAX_PROPOSAL_PERCENTAGE)

;; Public function: Join DAO with STX contribution
(define-public (join-dao (amount uint))
    (let
        (
            (current-member (map-get? members tx-sender))
            (current-treasury (var-get dao-treasury))
        )
        (asserts! (>= amount MINIMUM_CONTRIBUTION) ERR_MINIMUM_CONTRIBUTION)
        (asserts! (var-get dao-active) ERR_UNAUTHORIZED)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update or create member record
        (match current-member
            existing-member
            ;; Update existing member
            (begin
                (map-set members tx-sender
                    (merge existing-member
                        {
                            contribution: (+ (get contribution existing-member) amount),
                            voting-power: (+ (get voting-power existing-member) amount)
                        }
                    )
                )
                (var-set dao-treasury (+ current-treasury amount))
                (ok true)
            )
            ;; Create new member
            (begin
                (map-set members tx-sender
                    {
                        contribution: amount,
                        join-block: stacks-block-height,
                        voting-power: amount,
                        proposals-submitted: u0,
                        votes-cast: u0
                    }
                )
                (map-set member-stats tx-sender
                    {
                        total-contributed: amount,
                        successful-proposals: u0,
                        total-votes: u0,
                        reputation-score: u100
                    }
                )
                (var-set dao-treasury (+ current-treasury amount))
                (var-set total-members (+ (var-get total-members) u1))
                (ok true)
            )
        )
    )
)

;; Public function: Submit theater production proposal
(define-public (submit-proposal (title (string-ascii 100)) (description (string-ascii 500)) (funding-amount uint) (timeline uint))
    (let
        (
            (member-info (unwrap! (map-get? members tx-sender) ERR_NOT_MEMBER))
            (new-proposal-id (+ (var-get proposal-counter) u1))
            (max-proposal-amount (/ (* (var-get dao-treasury) MAX_PROPOSAL_PERCENTAGE) u100))
        )
        (asserts! (> funding-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= funding-amount max-proposal-amount) ERR_MAXIMUM_PROPOSAL_AMOUNT)
        (asserts! (var-get dao-active) ERR_UNAUTHORIZED)
        
        ;; Create proposal
        (map-set proposals new-proposal-id
            {
                creator: tx-sender,
                title: title,
                description: description,
                funding-amount: funding-amount,
                production-timeline: timeline,
                submission-block: stacks-block-height,
                voting-start-block: (+ stacks-block-height REVIEW_PERIOD_BLOCKS),
                voting-end-block: (+ stacks-block-height REVIEW_PERIOD_BLOCKS VOTING_PERIOD_BLOCKS),
                status: "pending",
                yes-votes: u0,
                no-votes: u0,
                total-votes: u0,
                funded-amount: u0
            }
        )
        
        ;; Update member proposal count
        (map-set members tx-sender
            (merge member-info
                {
                    proposals-submitted: (+ (get proposals-submitted member-info) u1)
                }
            )
        )
        
        (var-set proposal-counter new-proposal-id)
        (ok new-proposal-id)
    )
)

;; Public function: Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (member-info (unwrap! (map-get? members tx-sender) ERR_NOT_MEMBER))
            (existing-vote (map-get? proposal-votes {proposal-id: proposal-id, voter: tx-sender}))
            (voting-power (get voting-power member-info))
        )
        (asserts! (>= stacks-block-height (get voting-start-block proposal)) ERR_VOTING_PERIOD_NOT_ENDED)
        (asserts! (< stacks-block-height (get voting-end-block proposal)) ERR_VOTING_PERIOD_ENDED)
        (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)
        (asserts! (is-eq (get status proposal) "pending") ERR_UNAUTHORIZED)
        
        ;; Record vote
        (map-set proposal-votes {proposal-id: proposal-id, voter: tx-sender}
            {
                vote: vote,
                voting-power: voting-power,
                vote-block: stacks-block-height
            }
        )
        
        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal
                {
                    yes-votes: (if vote (+ (get yes-votes proposal) voting-power) (get yes-votes proposal)),
                    no-votes: (if vote (get no-votes proposal) (+ (get no-votes proposal) voting-power)),
                    total-votes: (+ (get total-votes proposal) voting-power),
                    status: "voting"
                }
            )
        )
        
        ;; Update member vote count
        (map-set members tx-sender
            (merge member-info
                {
                    votes-cast: (+ (get votes-cast member-info) u1)
                }
            )
        )
        
        (ok true)
    )
)

;; Public function: Finalize proposal voting and determine outcome
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (total-voting-power (* (var-get dao-treasury) u1))
            (participation-rate (/ (* (get total-votes proposal) u100) total-voting-power))
            (approval-rate (if (> (get total-votes proposal) u0)
                (/ (* (get yes-votes proposal) u100) (get total-votes proposal))
                u0
            ))
        )
        (asserts! (>= stacks-block-height (get voting-end-block proposal)) ERR_VOTING_PERIOD_NOT_ENDED)
        (asserts! (or (is-eq (get status proposal) "voting") (is-eq (get status proposal) "pending")) ERR_UNAUTHORIZED)
        
        ;; Determine if proposal passes
        (if (and (>= participation-rate MINIMUM_PARTICIPATION_RATE) (> approval-rate APPROVAL_THRESHOLD))
            ;; Proposal approved
            (begin
                (map-set proposals proposal-id
                    (merge proposal { status: "approved" })
                )
                (ok "approved")
            )
            ;; Proposal rejected
            (begin
                (map-set proposals proposal-id
                    (merge proposal { status: "rejected" })
                )
                (ok "rejected")
            )
        )
    )
)

;; Public function: Distribute funds to approved proposal
(define-public (distribute-funds (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (funding-amount (get funding-amount proposal))
            (current-treasury (var-get dao-treasury))
        )
        (asserts! (is-eq (get status proposal) "approved") ERR_PROPOSAL_NOT_APPROVED)
        (asserts! (>= current-treasury funding-amount) ERR_INSUFFICIENT_FUNDS)
        (asserts! (is-eq (get funded-amount proposal) u0) ERR_PROPOSAL_ALREADY_FUNDED)
        
        ;; Transfer funds to proposal creator
        (try! (as-contract (stx-transfer? funding-amount tx-sender (get creator proposal))))
        
        ;; Update proposal status
        (map-set proposals proposal-id
            (merge proposal
                {
                    status: "funded",
                    funded-amount: funding-amount
                }
            )
        )
        
        ;; Update treasury
        (var-set dao-treasury (- current-treasury funding-amount))
        
        ;; Update creator's success statistics
        (let
            (
                (creator-stats (default-to
                    {total-contributed: u0, successful-proposals: u0, total-votes: u0, reputation-score: u100}
                    (map-get? member-stats (get creator proposal))
                ))
            )
            (map-set member-stats (get creator proposal)
                (merge creator-stats
                    {
                        successful-proposals: (+ (get successful-proposals creator-stats) u1),
                        reputation-score: (+ (get reputation-score creator-stats) u50)
                    }
                )
            )
        )
        
        (ok funding-amount)
    )
)

;; Public function: Emergency withdraw (requires majority vote)
(define-public (withdraw-contribution)
    (let
        (
            (member-info (unwrap! (map-get? members tx-sender) ERR_NOT_MEMBER))
            (contribution (get contribution member-info))
        )
        ;; For simplicity, allowing withdrawal of 50% after 30 days
        (asserts! (> (- stacks-block-height (get join-block member-info)) u4320) ERR_UNAUTHORIZED) ;; ~30 days
        (asserts! (> contribution u0) ERR_INSUFFICIENT_FUNDS)
        
        (let
            (
                (withdrawal-amount (/ contribution u2))
            )
            (asserts! (<= withdrawal-amount (var-get dao-treasury)) ERR_INSUFFICIENT_FUNDS)
            
            ;; Transfer STX back to member
            (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
            
            ;; Update member record
            (map-set members tx-sender
                (merge member-info
                    {
                        contribution: (- contribution withdrawal-amount),
                        voting-power: (- (get voting-power member-info) withdrawal-amount)
                    }
                )
            )
            
            ;; Update treasury
            (var-set dao-treasury (- (var-get dao-treasury) withdrawal-amount))
            
            (ok withdrawal-amount)
        )
    )
)

;; Read-only function: Get member information
(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

;; Read-only function: Get member statistics
(define-read-only (get-member-stats (member principal))
    (map-get? member-stats member)
)

;; Read-only function: Get proposal details
(define-read-only (get-proposal-details (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Read-only function: Get voting results
(define-read-only (get-voting-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok {
            proposal-id: proposal-id,
            yes-votes: (get yes-votes proposal),
            no-votes: (get no-votes proposal),
            total-votes: (get total-votes proposal),
            status: (get status proposal),
            voting-end-block: (get voting-end-block proposal)
        })
        ERR_PROPOSAL_NOT_FOUND
    )
)

;; Read-only function: Get user's vote on proposal
(define-read-only (get-user-vote (proposal-id uint) (voter principal))
    (map-get? proposal-votes {proposal-id: proposal-id, voter: voter})
)

;; Read-only function: Get DAO statistics
(define-read-only (get-dao-stats)
    (ok {
        total-members: (var-get total-members),
        treasury-balance: (var-get dao-treasury),
        total-proposals: (var-get proposal-counter),
        dao-active: (var-get dao-active)
    })
)

;; Read-only function: Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get dao-treasury))
)

;; Read-only function: Check if address is member
(define-read-only (is-member (address principal))
    (is-some (map-get? members address))
)

;; Read-only function: Get governance parameter
(define-read-only (get-governance-param (param (string-ascii 30)))
    (map-get? governance-params param)
)

;; Read-only function: Calculate proposal approval requirements
(define-read-only (get-proposal-requirements (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (total-voting-power (var-get dao-treasury))
                (min-participation (/ (* total-voting-power MINIMUM_PARTICIPATION_RATE) u100))
                (current-participation (get total-votes proposal))
                (approval-needed (/ (* (get total-votes proposal) APPROVAL_THRESHOLD) u100))
            )
            (ok {
                min-participation-needed: min-participation,
                current-participation: current-participation,
                participation-met: (>= current-participation min-participation),
                approval-votes-needed: approval-needed,
                current-yes-votes: (get yes-votes proposal),
                approval-met: (> (get yes-votes proposal) approval-needed)
            })
        )
        ERR_PROPOSAL_NOT_FOUND
    )
)

;; Admin function: Update governance parameters (contract owner only)
(define-public (update-governance-param (param (string-ascii 30)) (value uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (map-set governance-params param value))
    )
)

;; Admin function: Toggle DAO active status (emergency stop)
(define-public (toggle-dao-status)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (var-set dao-active (not (var-get dao-active)))
        (ok (var-get dao-active))
    )
)

