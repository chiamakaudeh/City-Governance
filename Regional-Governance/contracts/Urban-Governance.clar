;; Decentralized Community Infrastructure Governance Contract
;; Enables transparent, community-driven decision-making for local infrastructure projects
;; through stake-weighted voting and on-chain fund management

;; Error codes for access control and authorization
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-PRINCIPAL (err u112))

;; Error codes for project lifecycle management
(define-constant ERR-PROJECT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-PROJECT-STATUS (err u102))
(define-constant ERR-PROJECT-ALREADY-EXECUTED (err u110))

;; Error codes for voting process
(define-constant ERR-VOTING-PERIOD-EXPIRED (err u103))
(define-constant ERR-VOTING-PERIOD-ACTIVE (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-INVALID-VOTING-PERIOD (err u109))
(define-constant ERR-QUORUM-NOT-MET (err u111))
(define-constant ERR-NOT-ELIGIBLE-VOTER (err u108))

;; Error codes for financial operations
(define-constant ERR-INSUFFICIENT-FUNDS (err u106))
(define-constant ERR-INVALID-AMOUNT (err u107))

;; Error codes for data validation
(define-constant ERR-INVALID-STRING-LENGTH (err u113))

;; Project lifecycle status identifiers
(define-constant status-proposed u0)
(define-constant status-voting u1)
(define-constant status-approved u2)
(define-constant status-rejected u3)
(define-constant status-executed u4)

;; Voting period constraints in blockchain blocks
(define-constant min-voting-period u144) ;; Approximately 24 hours
(define-constant max-voting-period u1008) ;; Approximately 1 week

;; Financial thresholds and requirements
(define-constant min-proposal-amount u1000000) ;; 1 STX minimum proposal budget
(define-constant quorum-percentage u20) ;; 20% of registered voters required

;; String length validation bounds
(define-constant min-title-length u5)
(define-constant max-title-length u100)
(define-constant min-description-length u10)
(define-constant max-description-length u500)

;; Global contract state variables
(define-data-var contract-owner principal tx-sender)
(define-data-var next-proposal-id uint u1)
(define-data-var total-active-voters uint u0)
(define-data-var minimum-voting-stake uint u1000000) ;; 1 STX required to vote

;; Administrative access control mapping
(define-map authorized-administrators principal bool)

;; Core proposal data structure with comprehensive metadata
(define-map infrastructure-proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    budget: uint,
    voting-start: uint,
    voting-end: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    status: uint,
    created-at: uint
  }
)

;; Individual vote tracking to prevent duplicate voting
(define-map voter-decisions
  {project-id: uint, voter: principal}
  {vote: bool, voted-at: uint}
)

;; Registered voter registry with stake information
(define-map community-voters
  principal
  {
    stake: uint,
    registration-date: uint,
    is-active: bool
  }
)

;; Financial contributions tracking per proposal
(define-map proposal-funding
  {project-id: uint, contributor: principal}
  uint
)

;; Whitelist of approved fund recipients
(define-map verified-recipients principal bool)

;; Validates if caller is the contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Validates if caller has administrative privileges
(define-private (is-authorized-administrator)
  (or (is-contract-owner) (default-to false (map-get? authorized-administrators tx-sender)))
)

;; Returns current blockchain height
(define-private (get-current-block)
  block-height
)

;; Checks if voter meets eligibility requirements
(define-private (is-eligible-voter (voter principal))
  (match (map-get? community-voters voter)
    voter-data (and 
      (get is-active voter-data)
      (>= (get stake voter-data) (var-get minimum-voting-stake))
    )
    false
  )
)

;; Calculates minimum votes needed for quorum
(define-private (calculate-quorum)
  (/ (* (var-get total-active-voters) quorum-percentage) u100)
)

;; Validates string length is within acceptable range
(define-private (is-valid-string-length (str (string-ascii 500)) (min-len uint) (max-len uint))
  (let ((str-len (len str)))
    (and (>= str-len min-len) (<= str-len max-len))
  )
)

;; Validates proposal title meets length requirements
(define-private (is-valid-title (title (string-ascii 100)))
  (is-valid-string-length title min-title-length max-title-length)
)

;; Validates proposal description meets length requirements
(define-private (is-valid-description (description (string-ascii 500)))
  (is-valid-string-length description min-description-length max-description-length)
)

;; Ensures principal address is valid and not zero address
(define-private (is-valid-principal (addr principal))
  (not (is-eq addr 'SP000000000000000000002Q6VF78))
)

;; Grants administrative privileges to a new administrator
(define-public (add-authorized-administrator (admin principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal admin) ERR-INVALID-PRINCIPAL)
    (map-set authorized-administrators admin true)
    (ok true)
  )
)

;; Revokes administrative privileges from an administrator
(define-public (remove-authorized-administrator (admin principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal admin) ERR-INVALID-PRINCIPAL)
    (map-delete authorized-administrators admin)
    (ok true)
  )
)

;; Adds a principal to the verified recipients whitelist
(define-public (add-verified-recipient (recipient principal))
  (begin
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal recipient) ERR-INVALID-PRINCIPAL)
    (map-set verified-recipients recipient true)
    (ok true)
  )
)

;; Removes a principal from the verified recipients whitelist
(define-public (remove-verified-recipient (recipient principal))
  (begin
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal recipient) ERR-INVALID-PRINCIPAL)
    (map-delete verified-recipients recipient)
    (ok true)
  )
)

;; Registers a new voter by staking required tokens
(define-public (register-as-voter (stake-amount uint))
  (begin
    (asserts! (>= stake-amount (var-get minimum-voting-stake)) ERR-INSUFFICIENT-FUNDS)
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
    (map-set community-voters tx-sender {
      stake: stake-amount,
      registration-date: (get-current-block),
      is-active: true
    })
    (var-set total-active-voters (+ (var-get total-active-voters) u1))
    (ok true)
  )
)

;; Allows registered voter to increase their stake
(define-public (increase-voter-stake (additional-stake uint))
  (let ((current-voter (unwrap! (map-get? community-voters tx-sender) ERR-NOT-ELIGIBLE-VOTER)))
    (asserts! (> additional-stake u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? additional-stake tx-sender (as-contract tx-sender)))
    (map-set community-voters tx-sender 
      (merge current-voter {stake: (+ (get stake current-voter) additional-stake)})
    )
    (ok true)
  )
)

;; Deactivates a voter's eligibility (admin function)
(define-public (deactivate-voter (voter principal))
  (begin
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal voter) ERR-INVALID-PRINCIPAL)
    (match (map-get? community-voters voter)
      voter-data (begin
        (asserts! (get is-active voter-data) ERR-NOT-ELIGIBLE-VOTER)
        (map-set community-voters voter (merge voter-data {is-active: false}))
        (var-set total-active-voters (- (var-get total-active-voters) u1))
        (ok true)
      )
      ERR-NOT-ELIGIBLE-VOTER
    )
  )
)

;; Creates a new infrastructure project proposal
(define-public (create-infrastructure-proposal 
  (title (string-ascii 100)) 
  (description (string-ascii 500)) 
  (budget uint)
  (voting-period uint)
)
  (let ((proposal-id (var-get next-proposal-id))
        (current-block (get-current-block)))
    (asserts! (is-eligible-voter tx-sender) ERR-NOT-ELIGIBLE-VOTER)
    (asserts! (>= budget min-proposal-amount) ERR-INVALID-AMOUNT)
    (asserts! (and (>= voting-period min-voting-period) (<= voting-period max-voting-period)) ERR-INVALID-VOTING-PERIOD)
    (asserts! (is-valid-title title) ERR-INVALID-STRING-LENGTH)
    (asserts! (is-valid-description description) ERR-INVALID-STRING-LENGTH)
    
    (map-set infrastructure-proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      budget: budget,
      voting-start: u0,
      voting-end: u0,
      votes-for: u0,
      votes-against: u0,
      total-voters: u0,
      status: status-proposed,
      created-at: current-block
    })
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Initiates the voting period for a proposal
(define-public (initiate-voting (project-id uint) (voting-period uint))
  (let ((proposal (unwrap! (map-get? infrastructure-proposals project-id) ERR-PROJECT-NOT-FOUND))
        (current-block (get-current-block)))
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get status proposal) status-proposed) ERR-INVALID-PROJECT-STATUS)
    (asserts! (and (>= voting-period min-voting-period) (<= voting-period max-voting-period)) ERR-INVALID-VOTING-PERIOD)
    
    (map-set infrastructure-proposals project-id 
      (merge proposal {
        voting-start: current-block,
        voting-end: (+ current-block voting-period),
        status: status-voting
      })
    )
    (ok true)
  )
)

;; Records a voter's decision on a proposal
(define-public (cast-vote (project-id uint) (support-proposal bool))
  (let ((proposal (unwrap! (map-get? infrastructure-proposals project-id) ERR-PROJECT-NOT-FOUND))
        (current-block (get-current-block))
        (vote-key {project-id: project-id, voter: tx-sender}))
    
    (asserts! (is-eligible-voter tx-sender) ERR-NOT-ELIGIBLE-VOTER)
    (asserts! (is-eq (get status proposal) status-voting) ERR-INVALID-PROJECT-STATUS)
    (asserts! (<= current-block (get voting-end proposal)) ERR-VOTING-PERIOD-EXPIRED)
    (asserts! (>= current-block (get voting-start proposal)) ERR-VOTING-PERIOD-EXPIRED)
    (asserts! (is-none (map-get? voter-decisions vote-key)) ERR-ALREADY-VOTED)
    
    (map-set voter-decisions vote-key {
      vote: support-proposal,
      voted-at: current-block
    })
    
    (if support-proposal
      (map-set infrastructure-proposals project-id 
        (merge proposal {
          votes-for: (+ (get votes-for proposal) u1),
          total-voters: (+ (get total-voters proposal) u1)
        })
      )
      (map-set infrastructure-proposals project-id 
        (merge proposal {
          votes-against: (+ (get votes-against proposal) u1),
          total-voters: (+ (get total-voters proposal) u1)
        })
      )
    )
    (ok true)
  )
)

;; Concludes voting and determines proposal outcome
(define-public (conclude-voting (project-id uint))
  (let ((proposal (unwrap! (map-get? infrastructure-proposals project-id) ERR-PROJECT-NOT-FOUND))
        (current-block (get-current-block))
        (required-quorum (calculate-quorum)))
    
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get status proposal) status-voting) ERR-INVALID-PROJECT-STATUS)
    (asserts! (> current-block (get voting-end proposal)) ERR-VOTING-PERIOD-ACTIVE)
    (asserts! (>= (get total-voters proposal) required-quorum) ERR-QUORUM-NOT-MET)
    
    (let ((new-status (if (> (get votes-for proposal) (get votes-against proposal))
                        status-approved
                        status-rejected)))
      (map-set infrastructure-proposals project-id (merge proposal {status: new-status}))
      (ok new-status)
    )
  )
)

;; Allows community members to fund approved proposals
(define-public (fund-approved-proposal (project-id uint) (amount uint))
  (let ((proposal (unwrap! (map-get? infrastructure-proposals project-id) ERR-PROJECT-NOT-FOUND))
        (funding-key {project-id: project-id, contributor: tx-sender}))
    
    (asserts! (is-eq (get status proposal) status-approved) ERR-INVALID-PROJECT-STATUS)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (match (map-get? proposal-funding funding-key)
      existing-contribution 
        (map-set proposal-funding funding-key (+ existing-contribution amount))
      (map-set proposal-funding funding-key amount)
    )
    (ok true)
  )
)

;; Executes an approved proposal by transferring funds to recipient
(define-public (execute-approved-proposal (project-id uint) (recipient principal))
  (let ((proposal (unwrap! (map-get? infrastructure-proposals project-id) ERR-PROJECT-NOT-FOUND)))
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal recipient) ERR-INVALID-PRINCIPAL)
    (asserts! (default-to false (map-get? verified-recipients recipient)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get status proposal) status-approved) ERR-INVALID-PROJECT-STATUS)
    
    (try! (as-contract (stx-transfer? (get budget proposal) tx-sender recipient)))
    
    (map-set infrastructure-proposals project-id (merge proposal {status: status-executed}))
    (ok true)
  )
)

;; Retrieves complete proposal information
(define-read-only (get-proposal-details (project-id uint))
  (map-get? infrastructure-proposals project-id)
)

;; Retrieves voter's decision for a specific proposal
(define-read-only (get-voter-decision (project-id uint) (voter principal))
  (map-get? voter-decisions {project-id: project-id, voter: voter})
)

;; Retrieves voter registration and stake information
(define-read-only (get-voter-details (voter principal))
  (map-get? community-voters voter)
)

;; Retrieves contribution amount for a specific proposal
(define-read-only (get-contribution-amount (project-id uint) (contributor principal))
  (default-to u0 (map-get? proposal-funding {project-id: project-id, contributor: contributor}))
)

;; Checks if principal has administrative privileges
(define-read-only (has-admin-privileges (principal principal))
  (or (is-eq principal (var-get contract-owner)) 
      (default-to false (map-get? authorized-administrators principal)))
)

;; Checks if recipient is whitelisted for fund disbursement
(define-read-only (is-verified-recipient (recipient principal))
  (default-to false (map-get? verified-recipients recipient))
)

;; Returns comprehensive contract statistics
(define-read-only (get-governance-statistics)
  {
    total-proposals: (- (var-get next-proposal-id) u1),
    active-voters: (var-get total-active-voters),
    minimum-stake: (var-get minimum-voting-stake),
    contract-owner: (var-get contract-owner)
  }
)

;; Determines if voting is currently active for a proposal
(define-read-only (is-voting-period-active (project-id uint))
  (match (map-get? infrastructure-proposals project-id)
    proposal (let ((current-block (get-current-block)))
      (and 
        (is-eq (get status proposal) status-voting)
        (>= current-block (get voting-start proposal))
        (<= current-block (get voting-end proposal))
      )
    )
    false
  )
)

;; Retrieves voting results and quorum status for a proposal
(define-read-only (get-proposal-results (project-id uint))
  (match (map-get? infrastructure-proposals project-id)
    proposal (some {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-voters: (get total-voters proposal),
      quorum-met: (>= (get total-voters proposal) (calculate-quorum)),
      status: (get status proposal)
    })
    none
  )
)

;; Transfers contract ownership to a new owner
(define-public (transfer-contract-ownership (new-owner principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-principal new-owner) ERR-INVALID-PRINCIPAL)
    (asserts! (not (is-eq new-owner (var-get contract-owner))) ERR-INVALID-PRINCIPAL)
    (map-delete authorized-administrators (var-get contract-owner))
    (map-set authorized-administrators new-owner true)
    (var-set contract-owner new-owner)
    (ok true)
  )
)

;; Updates the minimum stake requirement for voting eligibility
(define-public (update-minimum-voting-stake (new-amount uint))
  (begin
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> new-amount u0) ERR-INVALID-AMOUNT)
    (var-set minimum-voting-stake new-amount)
    (ok true)
  )
)