
;; title: DemocracyVault
;; version: 1.0.0
;; summary: A tamper-proof voting infrastructure for presidential primaries and general elections
;; description: Smart contract enabling secure, transparent, and verifiable voting on the Stacks blockchain

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-ELECTION-NOT-FOUND (err u103))
(define-constant ERR-ELECTION-NOT-ACTIVE (err u104))
(define-constant ERR-ELECTION-ALREADY-EXISTS (err u105))
(define-constant ERR-CANDIDATE-NOT-FOUND (err u106))
(define-constant ERR-CANDIDATE-ALREADY-EXISTS (err u107))
(define-constant ERR-ALREADY-VOTED (err u108))
(define-constant ERR-INVALID-ELECTION-TYPE (err u109))
(define-constant ERR-ELECTION-NOT-ENDED (err u110))
(define-constant ERR-INVALID-DATES (err u111))
(define-constant ERR-NOT-ELIGIBLE (err u112))
(define-constant ERR-VOTER-NOT-FOUND (err u113))

;; Election types
(define-constant ELECTION-TYPE-PRIMARY u1)
(define-constant ELECTION-TYPE-GENERAL u2)

;; Roles
(define-constant ROLE-ADMIN u1)
(define-constant ROLE-VOTER u2)

;; data vars
;;

;; Contract owner/administrator
(define-data-var contract-owner principal tx-sender)

;; Election ID counter
(define-data-var election-id-counter uint u0)

;; data maps
;;

;; Store voter registration information
(define-map voters
    principal
    {
        registered-at: uint,
        voter-id: (string-ascii 50),
        district: (string-ascii 100),
        eligible: bool
    }
)

;; Store election officials/administrators
(define-map admins
    principal
    {
        added-at: uint,
        added-by: principal
    }
)

;; Store elections
(define-map elections
    uint ;; election-id
    {
        title: (string-ascii 200),
        election-type: uint, ;; 1 = primary, 2 = general
        start-block: uint,
        end-block: uint,
        created-by: principal,
        created-at: uint,
        active: bool,
        finalized: bool
    }
)

;; Store candidates for each election
(define-map candidates
    { election-id: uint, candidate-id: uint }
    {
        name: (string-ascii 100),
        party: (string-ascii 50),
        description: (string-ascii 500),
        registered-at: uint,
        active: bool
    }
)

;; Track candidate count per election
(define-map election-candidate-count
    uint ;; election-id
    uint ;; count
)

;; Store votes - one vote per voter per election
(define-map votes
    { voter: principal, election-id: uint }
    {
        candidate-id: uint,
        voted-at: uint,
        vote-hash: (buff 32) ;; hash of the vote for verification
    }
)

;; Store vote counts per candidate per election
(define-map vote-counts
    { election-id: uint, candidate-id: uint }
    uint ;; vote count
)

;; Track if a voter has voted in an election
(define-map has-voted
    { voter: principal, election-id: uint }
    bool
)

;; public functions
;;

;; Initialize contract - can only be called once by deployer
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (map-set admins tx-sender {
            added-at: block-height,
            added-by: tx-sender
        })
        (ok true)
    )
)

;; Add an election administrator
(define-public (add-admin (new-admin principal))
    (begin
        (asserts! (or
            (is-eq tx-sender (var-get contract-owner))
            (is-some (map-get? admins tx-sender))
        ) ERR-NOT-AUTHORIZED)
        (map-set admins new-admin {
            added-at: block-height,
            added-by: tx-sender
        })
        (ok true)
    )
)

;; Remove an election administrator
(define-public (remove-admin (admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-eq admin (var-get contract-owner))) ERR-NOT-AUTHORIZED)
        (map-delete admins admin)
        (ok true)
    )
)

;; Register a voter
(define-public (register-voter (voter principal) (voter-id (string-ascii 50)) (district (string-ascii 100)))
    (begin
        (asserts! (or
            (is-eq tx-sender (var-get contract-owner))
            (is-some (map-get? admins tx-sender))
        ) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? voters voter)) ERR-ALREADY-REGISTERED)
        (map-set voters voter {
            registered-at: block-height,
            voter-id: voter-id,
            district: district,
            eligible: true
        })
        (ok true)
    )
)

;; Update voter eligibility
(define-public (update-voter-eligibility (voter principal) (eligible bool))
    (begin
        (asserts! (or
            (is-eq tx-sender (var-get contract-owner))
            (is-some (map-get? admins tx-sender))
        ) ERR-NOT-AUTHORIZED)
        (let ((voter-data (unwrap! (map-get? voters voter) ERR-VOTER-NOT-FOUND)))
            (map-set voters voter (merge voter-data { eligible: eligible }))
            (ok true)
        )
    )
)

;; Create a new election
(define-public (create-election
    (title (string-ascii 200))
    (election-type uint)
    (start-block uint)
    (end-block uint))
    (let
        ((election-id (+ (var-get election-id-counter) u1)))
        (asserts! (or
            (is-eq tx-sender (var-get contract-owner))
            (is-some (map-get? admins tx-sender))
        ) ERR-NOT-AUTHORIZED)
        (asserts! (or (is-eq election-type ELECTION-TYPE-PRIMARY)
                     (is-eq election-type ELECTION-TYPE-GENERAL)) ERR-INVALID-ELECTION-TYPE)
        (asserts! (> end-block start-block) ERR-INVALID-DATES)
        (asserts! (> start-block block-height) ERR-INVALID-DATES)

        (map-set elections election-id {
            title: title,
            election-type: election-type,
            start-block: start-block,
            end-block: end-block,
            created-by: tx-sender,
            created-at: block-height,
            active: true,
            finalized: false
        })
        (map-set election-candidate-count election-id u0)
        (var-set election-id-counter election-id)
        (ok election-id)
    )
)

;; Register a candidate for an election
(define-public (register-candidate
    (election-id uint)
    (name (string-ascii 100))
    (party (string-ascii 50))
    (description (string-ascii 500)))
    (let
        ((election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
         (current-count (default-to u0 (map-get? election-candidate-count election-id)))
         (candidate-id (+ current-count u1)))

        (asserts! (or
            (is-eq tx-sender (var-get contract-owner))
            (is-some (map-get? admins tx-sender))
        ) ERR-NOT-AUTHORIZED)
        (asserts! (get active election) ERR-ELECTION-NOT-ACTIVE)
        (asserts! (< block-height (get start-block election)) ERR-ELECTION-NOT-ACTIVE)

        (map-set candidates
            { election-id: election-id, candidate-id: candidate-id }
            {
                name: name,
                party: party,
                description: description,
                registered-at: block-height,
                active: true
            }
        )
        (map-set election-candidate-count election-id candidate-id)
        (map-set vote-counts { election-id: election-id, candidate-id: candidate-id } u0)
        (ok candidate-id)
    )
)

;; Cast a vote
(define-public (cast-vote (election-id uint) (candidate-id uint))
    (let
        ((election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
         (voter-data (unwrap! (map-get? voters tx-sender) ERR-NOT-REGISTERED))
         (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) ERR-CANDIDATE-NOT-FOUND))
         (vote-hash (sha256 (concat (concat (uint-to-buff election-id) (uint-to-buff candidate-id)) (principal-to-buff tx-sender)))))

        ;; Check voter eligibility
        (asserts! (get eligible voter-data) ERR-NOT-ELIGIBLE)

        ;; Check election is active and within voting period
        (asserts! (get active election) ERR-ELECTION-NOT-ACTIVE)
        (asserts! (>= block-height (get start-block election)) ERR-ELECTION-NOT-ACTIVE)
        (asserts! (<= block-height (get end-block election)) ERR-ELECTION-NOT-ACTIVE)

        ;; Check if already voted
        (asserts! (not (default-to false (map-get? has-voted { voter: tx-sender, election-id: election-id }))) ERR-ALREADY-VOTED)

        ;; Check candidate is active
        (asserts! (get active candidate) ERR-CANDIDATE-NOT-FOUND)

        ;; Record the vote
        (map-set votes
            { voter: tx-sender, election-id: election-id }
            {
                candidate-id: candidate-id,
                voted-at: block-height,
                vote-hash: vote-hash
            }
        )

        ;; Mark as voted
        (map-set has-voted { voter: tx-sender, election-id: election-id } true)

        ;; Update vote count
        (let ((current-count (default-to u0 (map-get? vote-counts { election-id: election-id, candidate-id: candidate-id }))))
            (map-set vote-counts
                { election-id: election-id, candidate-id: candidate-id }
                (+ current-count u1))
        )

        (ok vote-hash)
    )
)

;; Finalize election (mark as complete and lock results)
(define-public (finalize-election (election-id uint))
    (let ((election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND)))
        (asserts! (or
            (is-eq tx-sender (var-get contract-owner))
            (is-some (map-get? admins tx-sender))
        ) ERR-NOT-AUTHORIZED)
        (asserts! (> block-height (get end-block election)) ERR-ELECTION-NOT-ENDED)
        (asserts! (not (get finalized election)) ERR-ELECTION-NOT-ACTIVE)

        (map-set elections election-id (merge election {
            active: false,
            finalized: true
        }))
        (ok true)
    )
)

;; read only functions
;;

;; Get voter information
(define-read-only (get-voter (voter principal))
    (map-get? voters voter)
)

;; Check if principal is an admin
(define-read-only (is-admin (principal principal))
    (is-some (map-get? admins principal))
)

;; Get election details
(define-read-only (get-election (election-id uint))
    (map-get? elections election-id)
)

;; Get candidate details
(define-read-only (get-candidate (election-id uint) (candidate-id uint))
    (map-get? candidates { election-id: election-id, candidate-id: candidate-id })
)

;; Get vote count for a candidate
(define-read-only (get-vote-count (election-id uint) (candidate-id uint))
    (default-to u0 (map-get? vote-counts { election-id: election-id, candidate-id: candidate-id }))
)

;; Check if voter has voted in an election
(define-read-only (has-voter-voted (voter principal) (election-id uint))
    (default-to false (map-get? has-voted { voter: voter, election-id: election-id }))
)

;; Get voter's vote details (returns none if not voted)
(define-read-only (get-vote (voter principal) (election-id uint))
    (map-get? votes { voter: voter, election-id: election-id })
)

;; Get total number of candidates in an election
(define-read-only (get-candidate-count (election-id uint))
    (default-to u0 (map-get? election-candidate-count election-id))
)

;; Get current election ID counter
(define-read-only (get-election-counter)
    (var-get election-id-counter)
)

;; Verify vote integrity
(define-read-only (verify-vote (voter principal) (election-id uint))
    (match (map-get? votes { voter: voter, election-id: election-id })
        vote-data (let
            ((expected-hash (sha256 (concat (concat (uint-to-buff election-id) (uint-to-buff (get candidate-id vote-data))) (principal-to-buff voter)))))
            (is-eq expected-hash (get vote-hash vote-data))
        )
        false
    )
)

;; Get election status
(define-read-only (get-election-status (election-id uint))
    (match (map-get? elections election-id)
        election (if (get finalized election)
            "finalized"
            (if (< block-height (get start-block election))
                "not-started"
                (if (> block-height (get end-block election))
                    "ended"
                    "active"
                )
            )
        )
        "not-found"
    )
)

;; private functions
;;

;; Helper function to convert uint to buffer
(define-private (uint-to-buff (n uint))
    (unwrap-panic (to-consensus-buff? n))
)

;; Helper function to convert principal to buffer
(define-private (principal-to-buff (p principal))
    (unwrap-panic (to-consensus-buff? p))
)
