;; title: EventDAO
;; version: 1.0.0
;; summary: Collaborative event coordination with preference aggregation
;; description: A smart contract for creating events, proposing options (dates/venues),
;;              and aggregating participant preferences to determine the best option.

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
(define-constant err-unauthorized (err u103))
(define-constant err-event-closed (err u104))
(define-constant err-invalid-option (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-event-not-closed (err u107))

;; data vars
;;
(define-data-var event-nonce uint u0)
(define-data-var option-nonce uint u0)

;; data maps
;;
;; Store event details
(define-map events
    { event-id: uint }
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        is-open: bool,
        created-at: uint,
        total-participants: uint
    }
)

;; Store event options (e.g., different dates or venues)
(define-map event-options
    { option-id: uint }
    {
        event-id: uint,
        option-name: (string-ascii 100),
        option-details: (string-utf8 200),
        vote-count: uint
    }
)

;; Track event options by event-id
(define-map event-option-ids
    { event-id: uint, index: uint }
    { option-id: uint }
)

;; Track number of options per event
(define-map event-option-count
    { event-id: uint }
    { count: uint }
)

;; Track participant votes
(define-map participant-votes
    { event-id: uint, participant: principal }
    { option-id: uint, voted-at: uint }
)

;; Track participants per event
(define-map event-participants
    { event-id: uint, participant: principal }
    { joined-at: uint }
)

;; public functions
;;

;; Create a new event
(define-public (create-event (title (string-ascii 100)) (description (string-utf8 500)))
    (let
        (
            (event-id (+ (var-get event-nonce) u1))
        )
        (map-set events
            { event-id: event-id }
            {
                creator: tx-sender,
                title: title,
                description: description,
                is-open: true,
                created-at: stacks-block-height,
                total-participants: u0
            }
        )
        (var-set event-nonce event-id)
        (map-set event-option-count { event-id: event-id } { count: u0 })
        (ok event-id)
    )
)

;; Add an option to an event (only creator can add options)
(define-public (add-event-option (event-id uint) (option-name (string-ascii 100)) (option-details (string-utf8 200)))
    (let
        (
            (event (unwrap! (map-get? events { event-id: event-id }) err-not-found))
            (option-id (+ (var-get option-nonce) u1))
            (current-count (default-to { count: u0 } (map-get? event-option-count { event-id: event-id })))
        )
        ;; Check if caller is the event creator
        (asserts! (is-eq tx-sender (get creator event)) err-unauthorized)
        ;; Check if event is still open
        (asserts! (get is-open event) err-event-closed)

        ;; Create the option
        (map-set event-options
            { option-id: option-id }
            {
                event-id: event-id,
                option-name: option-name,
                option-details: option-details,
                vote-count: u0
            }
        )

        ;; Track option ID by event
        (map-set event-option-ids
            { event-id: event-id, index: (get count current-count) }
            { option-id: option-id }
        )

        ;; Update option count
        (map-set event-option-count
            { event-id: event-id }
            { count: (+ (get count current-count) u1) }
        )

        (var-set option-nonce option-id)
        (ok option-id)
    )
)

;; Join an event as a participant
(define-public (join-event (event-id uint))
    (let
        (
            (event (unwrap! (map-get? events { event-id: event-id }) err-not-found))
        )
        ;; Check if event is still open
        (asserts! (get is-open event) err-event-closed)
        ;; Check if already joined
        (asserts! (is-none (map-get? event-participants { event-id: event-id, participant: tx-sender })) err-already-exists)

        ;; Add participant
        (map-set event-participants
            { event-id: event-id, participant: tx-sender }
            { joined-at: stacks-block-height }
        )

        ;; Update participant count
        (map-set events
            { event-id: event-id }
            (merge event { total-participants: (+ (get total-participants event) u1) })
        )

        (ok true)
    )
)

;; Vote for an option (participants can vote once per event)
(define-public (vote-for-option (event-id uint) (option-id uint))
    (let
        (
            (event (unwrap! (map-get? events { event-id: event-id }) err-not-found))
            (option (unwrap! (map-get? event-options { option-id: option-id }) err-not-found))
        )
        ;; Check if event is still open
        (asserts! (get is-open event) err-event-closed)
        ;; Check if option belongs to this event
        (asserts! (is-eq (get event-id option) event-id) err-invalid-option)
        ;; Check if participant has joined the event
        (asserts! (is-some (map-get? event-participants { event-id: event-id, participant: tx-sender })) err-unauthorized)
        ;; Check if participant hasn't voted yet
        (asserts! (is-none (map-get? participant-votes { event-id: event-id, participant: tx-sender })) err-already-voted)

        ;; Record vote
        (map-set participant-votes
            { event-id: event-id, participant: tx-sender }
            { option-id: option-id, voted-at: stacks-block-height }
        )

        ;; Update vote count
        (map-set event-options
            { option-id: option-id }
            (merge option { vote-count: (+ (get vote-count option) u1) })
        )

        (ok true)
    )
)

;; Change vote (participants can change their vote while event is open)
(define-public (change-vote (event-id uint) (new-option-id uint))
    (let
        (
            (event (unwrap! (map-get? events { event-id: event-id }) err-not-found))
            (new-option (unwrap! (map-get? event-options { option-id: new-option-id }) err-not-found))
            (existing-vote (unwrap! (map-get? participant-votes { event-id: event-id, participant: tx-sender }) err-not-found))
            (old-option (unwrap! (map-get? event-options { option-id: (get option-id existing-vote) }) err-not-found))
        )
        ;; Check if event is still open
        (asserts! (get is-open event) err-event-closed)
        ;; Check if new option belongs to this event
        (asserts! (is-eq (get event-id new-option) event-id) err-invalid-option)

        ;; Decrease old option vote count
        (map-set event-options
            { option-id: (get option-id existing-vote) }
            (merge old-option { vote-count: (- (get vote-count old-option) u1) })
        )

        ;; Increase new option vote count
        (map-set event-options
            { option-id: new-option-id }
            (merge new-option { vote-count: (+ (get vote-count new-option) u1) })
        )

        ;; Update vote record
        (map-set participant-votes
            { event-id: event-id, participant: tx-sender }
            { option-id: new-option-id, voted-at: stacks-block-height }
        )

        (ok true)
    )
)

;; Close event (only creator can close)
(define-public (close-event (event-id uint))
    (let
        (
            (event (unwrap! (map-get? events { event-id: event-id }) err-not-found))
        )
        ;; Check if caller is the event creator
        (asserts! (is-eq tx-sender (get creator event)) err-unauthorized)
        ;; Check if event is still open
        (asserts! (get is-open event) err-event-closed)

        ;; Close the event
        (map-set events
            { event-id: event-id }
            (merge event { is-open: false })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get event details
(define-read-only (get-event (event-id uint))
    (ok (map-get? events { event-id: event-id }))
)

;; Get option details
(define-read-only (get-option (option-id uint))
    (ok (map-get? event-options { option-id: option-id }))
)

;; Get option by event and index
(define-read-only (get-event-option-by-index (event-id uint) (index uint))
    (match (map-get? event-option-ids { event-id: event-id, index: index })
        entry (ok (map-get? event-options { option-id: (get option-id entry) }))
        (ok none)
    )
)

;; Get total number of options for an event
(define-read-only (get-event-option-count (event-id uint))
    (ok (default-to { count: u0 } (map-get? event-option-count { event-id: event-id })))
)

;; Get participant vote
(define-read-only (get-participant-vote (event-id uint) (participant principal))
    (ok (map-get? participant-votes { event-id: event-id, participant: participant }))
)

;; Check if participant has joined event
(define-read-only (has-joined-event (event-id uint) (participant principal))
    (ok (is-some (map-get? event-participants { event-id: event-id, participant: participant })))
)

;; Get current event nonce
(define-read-only (get-event-nonce)
    (ok (var-get event-nonce))
)

;; Get current option nonce
(define-read-only (get-option-nonce)
    (ok (var-get option-nonce))
)

;; private functions
;;
;; Note: To find the winning option, clients should iterate through all options
;; using get-event-option-by-index and compare vote counts off-chain.
