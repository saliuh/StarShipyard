;; StarShipyard - Interstellar Vessel Construction Protocol
;; Manage shipyards and assign crew to starships

;; Error codes
(define-constant ERR-NOT-CAPTAIN (err u500))
(define-constant ERR-SHIPYARD-EXISTS (err u501))
(define-constant ERR-SHIPYARD-NOT-FOUND (err u502))
(define-constant ERR-INVALID-CREW (err u503))
(define-constant ERR-FLEET-LAUNCHED (err u504))
(define-constant ERR-INVALID-ADMIRAL (err u505))
(define-constant ERR-INVALID-CLASS (err u506))
(define-constant ERR-INVALID-ALLOCATION (err u507))

;; Constants
(define-constant SHIP-CLASSES (list "SCOUT" "FRIGATE" "CRUISER" "DREADNOUGHT" "CARRIER"))
(define-constant MAX-CREW-SIZE u100)
(define-constant MIN-CREW-SIZE u1)

;; Data structures
(define-map shipyards
    principal
    {
        constructing: bool,
        admiral: principal,
        last-inspection: uint,
        launched: bool,
        total-crew: uint
    }
)

(define-map crew-assignments
    { captain: principal, member: principal }
    {
        crew-size: uint,
        ship-class: (string-ascii 11),
        mission-brief: (optional (string-utf8 256))
    }
)

(define-map captain-logs
    principal
    {
        last-docking: uint,
        patrol-duration: uint
    }
)

;; Data variables
(define-data-var fleet-commander principal tx-sender)
(define-data-var min-patrol-time uint u2592000)

;; Validation
(define-private (valid-class (class (string-ascii 11)))
    (is-some (index-of SHIP-CLASSES class))
)

(define-private (valid-crew-size (size uint))
    (and (>= size MIN-CREW-SIZE) (<= size MAX-CREW-SIZE))
)

(define-private (sanitize-crew (size uint))
    (if (valid-crew-size size) size MIN-CREW-SIZE)
)

;; Public functions
(define-public (construct-shipyard (admiral principal))
    (let ((captain tx-sender))
        (asserts! (not (is-eq admiral captain)) ERR-INVALID-ADMIRAL)
        (asserts! (is-none (map-get? shipyards captain)) ERR-SHIPYARD-EXISTS)
        (ok (map-set shipyards captain
            {
                constructing: true,
                admiral: admiral,
                last-inspection: block-height,
                launched: false,
                total-crew: u0
            }
        ))
    )
)

(define-public (assign-crew (member principal) (size uint) (class (string-ascii 11)) (brief (optional (string-utf8 256))))
    (let
        (
            (captain tx-sender)
            (yard (unwrap! (map-get? shipyards captain) ERR-SHIPYARD-NOT-FOUND))
            (current-assign (map-get? crew-assignments { captain: captain, member: member }))
            (current-size (default-to u0 (get crew-size current-assign)))
            (clean-size (sanitize-crew size))
        )
        (asserts! (not (is-eq member captain)) ERR-INVALID-CREW)
        (asserts! (not (get launched yard)) ERR-FLEET-LAUNCHED)
        (asserts! (valid-class class) ERR-INVALID-CLASS)
        (asserts! (<= (- (+ (get total-crew yard) clean-size) current-size) MAX-CREW-SIZE) ERR-INVALID-ALLOCATION)
        
        (map-set shipyards captain
            (merge yard { 
                total-crew: (- (+ (get total-crew yard) clean-size) current-size),
                last-inspection: block-height
            })
        )
        
        (ok (map-set crew-assignments { captain: captain, member: member }
            { crew-size: clean-size, ship-class: class, mission-brief: brief }
        ))
    )
)

(define-public (record-patrol (duration (optional uint)))
    (let
        (
            (captain tx-sender)
            (patrol-time (default-to (var-get min-patrol-time) duration))
        )
        (ok (map-set captain-logs captain
            { last-docking: block-height, patrol-duration: patrol-time }
        ))
    )
)

(define-public (launch-fleet (captain principal))
    (let
        (
            (admiral tx-sender)
            (yard (unwrap! (map-get? shipyards captain) ERR-SHIPYARD-NOT-FOUND))
        )
        (asserts! (is-eq admiral (get admiral yard)) ERR-NOT-CAPTAIN)
        (asserts! (not (get launched yard)) ERR-FLEET-LAUNCHED)
        
        (ok (map-set shipyards captain
            (merge yard { launched: true, constructing: false, last-inspection: block-height })
        ))
    )
)

;; Read-only functions
(define-read-only (get-shipyard (captain principal))
    (map-get? shipyards captain)
)

(define-read-only (get-crew-assignment (captain principal) (member principal))
    (map-get? crew-assignments { captain: captain, member: member })
)

(define-read-only (is-shipyard-operational (captain principal))
    (match (map-get? shipyards captain)
        yard (and (get constructing yard) (not (get launched yard)))
        false
    )
)