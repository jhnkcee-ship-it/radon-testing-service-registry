;; title: radon_testing_service_registry
;; version: 1.0.0
;; summary: Smart contract for Radon Testing Service Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INACTIVE u503)

(define-data-var service-counter uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map services
  { service-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    certification-level: (string-ascii 50),
    is-active: bool,
    created-at: uint,
    price-per-test: uint
  }
)

(define-map service-reviews
  { service-id: uint, reviewer: principal }
  { rating: uint, review-text: (string-ascii 500), timestamp: uint }
)

(define-map certifications
  { service-id: uint }
  { expiry-block: uint, cert-number: (string-ascii 50) }
)

(define-read-only (get-service (service-id uint))
  (map-get? services { service-id: service-id })
)

(define-read-only (get-service-certification (service-id uint))
  (map-get? certifications { service-id: service-id })
)

(define-read-only (get-service-review (service-id uint) (reviewer principal))
  (map-get? service-reviews { service-id: service-id, reviewer: reviewer })
)

(define-public (register-service
  (name (string-ascii 100))
  (location (string-ascii 200))
  (cert-level (string-ascii 50))
  (price uint)
)
  (let
    (
      (service-id (var-get service-counter))
    )
    (map-set services
      { service-id: service-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        certification-level: cert-level,
        is-active: true,
        created-at: burn-block-height,
        price-per-test: price
      }
    )
    (var-set service-counter (+ service-id u1))
    (ok service-id)
  )
)

(define-public (add-certification
  (service-id uint)
  (cert-number (string-ascii 50))
  (expiry-blocks uint)
)
  (let
    (
      (service (map-get? services { service-id: service-id }))
    )
    (if (is-none service)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic service)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set certifications
            { service-id: service-id }
            { cert-number: cert-number, expiry-block: (+ burn-block-height expiry-blocks) }
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (submit-review
  (service-id uint)
  (rating uint)
  (review-text (string-ascii 500))
)
  (if (> rating u5)
    (err ERR-INVALID-INPUT)
    (if (is-none (map-get? services { service-id: service-id }))
      (err ERR-NOT-FOUND)
      (begin
        (map-set service-reviews
          { service-id: service-id, reviewer: tx-sender }
          { rating: rating, review-text: review-text, timestamp: burn-block-height }
        )
        (ok true)
      )
    )
  )
)

(define-public (deactivate-service (service-id uint))
  (let
    (
      (service (map-get? services { service-id: service-id }))
    )
    (if (is-none service)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic service)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set services
            { service-id: service-id }
            (merge (unwrap-panic service) { is-active: false })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (update-service-price
  (service-id uint)
  (new-price uint)
)
  (let
    (
      (service (map-get? services { service-id: service-id }))
    )
    (if (is-none service)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic service)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set services
            { service-id: service-id }
            (merge (unwrap-panic service) { price-per-test: new-price })
          )
          (ok true)
        )
      )
    )
  )
)
