;; title: emergency_plumber_registry
;; version: 1.0.0
;; summary: Smart contract for Emergency Plumber Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-INPUT u400)
(define-constant CONTRACT-OWNER tx-sender)

(define-map plumbers
  { plumber-id: uint }
  {
    name: (string-ascii 100),
    phone: (string-ascii 20),
    service-area: (string-ascii 100),
    hourly-rate: uint,
    is-available: bool,
    response-time-minutes: uint,
    registered-at: uint,
    total-jobs: uint,
    rating: uint
  }
)

(define-map emergency-requests
  { request-id: uint }
  {
    requester: principal,
    location: (string-ascii 100),
    issue-description: (string-ascii 500),
    assigned-plumber: (optional uint),
    status: (string-ascii 20),
    created-at: uint,
    completed-at: (optional uint)
  }
)

(define-data-var next-plumber-id uint u1)
(define-data-var next-request-id uint u1)
(define-data-var total-plumbers uint u0)

(define-public (register-plumber (name (string-ascii 100)) (phone (string-ascii 20)) (service-area (string-ascii 100)) (hourly-rate uint) (response-time uint))
  (let
    ((plumber-id (var-get next-plumber-id)))
    (map-set plumbers
      { plumber-id: plumber-id }
      {
        name: name,
        phone: phone,
        service-area: service-area,
        hourly-rate: hourly-rate,
        is-available: true,
        response-time-minutes: response-time,
        registered-at: burn-block-height,
        total-jobs: u0,
        rating: u0
      }
    )
    (var-set next-plumber-id (+ plumber-id u1))
    (var-set total-plumbers (+ (var-get total-plumbers) u1))
    (ok plumber-id)
  )
)

(define-public (request-emergency-service (location (string-ascii 100)) (issue-description (string-ascii 500)))
  (let
    ((request-id (var-get next-request-id)))
    (map-set emergency-requests
      { request-id: request-id }
      {
        requester: tx-sender,
        location: location,
        issue-description: issue-description,
        assigned-plumber: none,
        status: "PENDING",
        created-at: burn-block-height,
        completed-at: none
      }
    )
    (var-set next-request-id (+ request-id u1))
    (ok request-id)
  )
)

(define-public (assign-plumber-to-request (request-id uint) (plumber-id uint))
  (let
    ((request (map-get? emergency-requests { request-id: request-id })))
    (match request
      request-data
      (let ((plumber (map-get? plumbers { plumber-id: plumber-id })))
        (match plumber
          plumber-data
          (begin
            (map-set emergency-requests
              { request-id: request-id }
              (merge request-data { assigned-plumber: (some plumber-id), status: "ASSIGNED" })
            )
            (ok true)
          )
          (err ERR-NOT-FOUND)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (complete-service (request-id uint) (rating uint))
  (let
    ((request (map-get? emergency-requests { request-id: request-id })))
    (match request
      request-data
      (begin
        (map-set emergency-requests
          { request-id: request-id }
          (merge request-data { status: "COMPLETED", completed-at: (some burn-block-height) })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-plumber-availability (plumber-id uint) (is-available bool))
  (let
    ((plumber (map-get? plumbers { plumber-id: plumber-id })))
    (match plumber
      plumber-data
      (begin
        (map-set plumbers
          { plumber-id: plumber-id }
          (merge plumber-data { is-available: is-available })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-plumber (plumber-id uint))
  (map-get? plumbers { plumber-id: plumber-id })
)

(define-read-only (get-request (request-id uint))
  (map-get? emergency-requests { request-id: request-id })
)

(define-read-only (get-total-plumbers)
  (ok (var-get total-plumbers))
)
