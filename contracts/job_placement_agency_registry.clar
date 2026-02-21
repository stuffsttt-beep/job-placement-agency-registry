;; title: job_placement_agency_registry
;; version: 1.0.0
;; summary: Smart contract for Job Placement Agency Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var next-agency-id uint u1)
(define-data-var contract-owner principal tx-sender)

(define-map agencies
  { agency-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    registered-at: uint,
    total-placements: uint,
    is-active: bool
  }
)

(define-map agency-by-owner
  { owner: principal }
  { agency-id: uint }
)

(define-map job-placements
  { placement-id: uint }
  {
    agency-id: uint,
    candidate-name: (string-ascii 100),
    position-title: (string-ascii 100),
    placement-date: uint,
    salary: uint
  }
)

(define-data-var next-placement-id uint u1)

(define-public (register-agency (agency-name (string-ascii 100)))
  (let
    (
      (new-id (var-get next-agency-id))
      (owner tx-sender)
    )
    (if (is-some (map-get? agency-by-owner { owner: owner }))
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set agencies
          { agency-id: new-id }
          {
            name: agency-name,
            owner: owner,
            registered-at: burn-block-height,
            total-placements: u0,
            is-active: true
          }
        )
        (map-set agency-by-owner
          { owner: owner }
          { agency-id: new-id }
        )
        (var-set next-agency-id (+ new-id u1))
        (ok new-id)
      )
    )
  )
)

(define-public (record-placement (agency-id uint) (candidate (string-ascii 100)) (position (string-ascii 100)) (salary uint))
  (let
    (
      (agency-data (unwrap! (map-get? agencies { agency-id: agency-id }) (err ERR-NOT-FOUND)))
      (placement-id (var-get next-placement-id))
    )
    (if (not (is-eq (get owner agency-data) tx-sender))
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set job-placements
          { placement-id: placement-id }
          {
            agency-id: agency-id,
            candidate-name: candidate,
            position-title: position,
            placement-date: burn-block-height,
            salary: salary
          }
        )
        (map-set agencies
          { agency-id: agency-id }
          {
            name: (get name agency-data),
            owner: (get owner agency-data),
            registered-at: (get registered-at agency-data),
            total-placements: (+ (get total-placements agency-data) u1),
            is-active: (get is-active agency-data)
          }
        )
        (var-set next-placement-id (+ placement-id u1))
        (ok placement-id)
      )
    )
  )
)

(define-public (deactivate-agency (agency-id uint))
  (let
    (
      (agency-data (unwrap! (map-get? agencies { agency-id: agency-id }) (err ERR-NOT-FOUND)))
    )
    (if (not (is-eq (get owner agency-data) tx-sender))
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set agencies
          { agency-id: agency-id }
          {
            name: (get name agency-data),
            owner: (get owner agency-data),
            registered-at: (get registered-at agency-data),
            total-placements: (get total-placements agency-data),
            is-active: false
          }
        )
        (ok true)
      )
    )
  )
)

(define-read-only (get-agency-info (agency-id uint))
  (map-get? agencies { agency-id: agency-id })
)

(define-read-only (get-agency-by-owner (owner principal))
  (map-get? agency-by-owner { owner: owner })
)

(define-read-only (get-placement-details (placement-id uint))
  (map-get? job-placements { placement-id: placement-id })
)
