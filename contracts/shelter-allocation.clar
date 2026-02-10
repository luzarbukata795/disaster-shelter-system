;; Disaster Evacuation and Shelter Token System
;; A decentralized platform for managing emergency shelter capacity allocation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-shelter-not-found (err u102))
(define-constant err-shelter-inactive (err u103))
(define-constant err-shelter-full (err u104))
(define-constant err-invalid-capacity (err u105))
(define-constant err-token-not-found (err u106))
(define-constant err-token-already-used (err u107))
(define-constant err-request-not-found (err u108))
(define-constant err-already-allocated (err u109))
(define-constant err-invalid-priority (err u110))
(define-constant err-shelter-exists (err u111))
(define-constant err-invalid-transfer (err u112))
(define-constant err-waitlist-full (err u113))

;; Priority levels
(define-constant priority-critical u4)
(define-constant priority-high u3)
(define-constant priority-medium u2)
(define-constant priority-standard u1)

;; Data Variables
(define-data-var shelter-nonce uint u0)
(define-data-var token-nonce uint u0)
(define-data-var request-nonce uint u0)
(define-data-var system-admin principal contract-owner)
(define-data-var total-shelters uint u0)
(define-data-var total-capacity uint u0)
(define-data-var total-occupied uint u0)
(define-data-var emergency-mode bool false)

;; Data Maps

;; Shelter registry with comprehensive details
(define-map shelters
  { shelter-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 150),
    latitude: int,
    longitude: int,
    operator: principal,
    max-capacity: uint,
    current-occupancy: uint,
    active: bool,
    has-medical: bool,
    has-pets: bool,
    created-at: uint,
    last-updated: uint
  }
)

;; Shelter operators authorization
(define-map shelter-operators
  { operator: principal }
  { authorized: bool, shelter-count: uint }
)

;; Allocation tokens for evacuees
(define-map shelter-tokens
  { token-id: uint }
  {
    evacuee: principal,
    shelter-id: uint,
    issued-at: uint,
    valid: bool,
    priority-level: uint,
    party-size: uint,
    checked-in: bool,
    checked-in-at: uint
  }
)

;; Evacuee token ownership tracking
(define-map evacuee-tokens
  { evacuee: principal }
  { token-id: uint, has-token: bool }
)

;; Shelter allocation requests
(define-map allocation-requests
  { request-id: uint }
  {
    requester: principal,
    priority-level: uint,
    party-size: uint,
    needs-medical: bool,
    has-pets: bool,
    preferred-location: (string-ascii 150),
    requested-at: uint,
    status: (string-ascii 20),
    allocated-shelter: (optional uint)
  }
)

;; Request tracking by evacuee
(define-map evacuee-requests
  { evacuee: principal }
  { request-id: uint, pending: bool }
)

;; Waitlist management
(define-map shelter-waitlist
  { shelter-id: uint, position: uint }
  { requester: principal, request-id: uint, added-at: uint }
)

;; Waitlist position counter per shelter
(define-map waitlist-counter
  { shelter-id: uint }
  { count: uint }
)

;; Shelter statistics
(define-map shelter-stats
  { shelter-id: uint }
  {
    total-served: uint,
    total-releases: uint,
    avg-stay-duration: uint,
    last-allocation: uint
  }
)

;; Administrative Functions

;; Initialize or update system administrator
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get system-admin)) err-owner-only)
    (ok (var-set system-admin new-admin))
  )
)

;; Toggle emergency mode for critical situations
(define-public (toggle-emergency-mode)
  (begin
    (asserts! (is-eq tx-sender (var-get system-admin)) err-owner-only)
    (ok (var-set emergency-mode (not (var-get emergency-mode))))
  )
)

;; Authorize shelter operator
(define-public (authorize-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get system-admin)) err-owner-only)
    (ok (map-set shelter-operators
      { operator: operator }
      { authorized: true, shelter-count: u0 }
    ))
  )
)

;; Revoke operator authorization
(define-public (revoke-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender (var-get system-admin)) err-owner-only)
    (ok (map-set shelter-operators
      { operator: operator }
      { authorized: false, shelter-count: u0 }
    ))
  )
)

;; Shelter Management Functions

;; Register a new shelter facility
(define-public (register-shelter
    (name (string-ascii 100))
    (location (string-ascii 150))
    (latitude int)
    (longitude int)
    (max-capacity uint)
    (has-medical bool)
    (has-pets bool)
  )
  (let
    (
      (shelter-id (+ (var-get shelter-nonce) u1))
      (operator-info (default-to { authorized: false, shelter-count: u0 }
        (map-get? shelter-operators { operator: tx-sender })))
    )
    (asserts! (or 
      (is-eq tx-sender (var-get system-admin))
      (get authorized operator-info)
    ) err-not-authorized)
    (asserts! (> max-capacity u0) err-invalid-capacity)
    
    (map-set shelters
      { shelter-id: shelter-id }
      {
        name: name,
        location: location,
        latitude: latitude,
        longitude: longitude,
        operator: tx-sender,
        max-capacity: max-capacity,
        current-occupancy: u0,
        active: true,
        has-medical: has-medical,
        has-pets: has-pets,
        created-at: burn-block-height,
        last-updated: burn-block-height
      }
    )
    
    (map-set shelter-stats
      { shelter-id: shelter-id }
      {
        total-served: u0,
        total-releases: u0,
        avg-stay-duration: u0,
        last-allocation: u0
      }
    )
    
    (map-set waitlist-counter
      { shelter-id: shelter-id }
      { count: u0 }
    )
    
    (map-set shelter-operators
      { operator: tx-sender }
      { 
        authorized: (get authorized operator-info),
        shelter-count: (+ (get shelter-count operator-info) u1)
      }
    )
    
    (var-set shelter-nonce shelter-id)
    (var-set total-shelters (+ (var-get total-shelters) u1))
    (var-set total-capacity (+ (var-get total-capacity) max-capacity))
    (ok shelter-id)
  )
)

;; Update shelter operational status
(define-public (update-shelter-status (shelter-id uint) (active bool))
  (let
    (
      (shelter (unwrap! (map-get? shelters { shelter-id: shelter-id }) err-shelter-not-found))
    )
    (asserts! (or
      (is-eq tx-sender (get operator shelter))
      (is-eq tx-sender (var-get system-admin))
    ) err-not-authorized)
    
    (ok (map-set shelters
      { shelter-id: shelter-id }
      (merge shelter { active: active, last-updated: burn-block-height })
    ))
  )
)

;; Update shelter capacity
(define-public (update-shelter-capacity (shelter-id uint) (new-capacity uint))
  (let
    (
      (shelter (unwrap! (map-get? shelters { shelter-id: shelter-id }) err-shelter-not-found))
      (old-capacity (get max-capacity shelter))
    )
    (asserts! (is-eq tx-sender (get operator shelter)) err-not-authorized)
    (asserts! (>= new-capacity (get current-occupancy shelter)) err-invalid-capacity)
    
    (var-set total-capacity (+ (- (var-get total-capacity) old-capacity) new-capacity))
    
    (ok (map-set shelters
      { shelter-id: shelter-id }
      (merge shelter { max-capacity: new-capacity, last-updated: burn-block-height })
    ))
  )
)

;; Evacuee Request Functions

;; Submit shelter allocation request
(define-public (request-shelter-spot
    (priority-level uint)
    (party-size uint)
    (needs-medical bool)
    (has-pets bool)
    (preferred-location (string-ascii 150))
  )
  (let
    (
      (request-id (+ (var-get request-nonce) u1))
      (existing-request (map-get? evacuee-requests { evacuee: tx-sender }))
    )
    (asserts! (is-none (map-get? evacuee-tokens { evacuee: tx-sender })) err-already-allocated)
    (asserts! (<= priority-level priority-critical) err-invalid-priority)
    (asserts! (> party-size u0) err-invalid-capacity)
    
    (map-set allocation-requests
      { request-id: request-id }
      {
        requester: tx-sender,
        priority-level: priority-level,
        party-size: party-size,
        needs-medical: needs-medical,
        has-pets: has-pets,
        preferred-location: preferred-location,
        requested-at: burn-block-height,
        status: "pending",
        allocated-shelter: none
      }
    )
    
    (map-set evacuee-requests
      { evacuee: tx-sender }
      { request-id: request-id, pending: true }
    )
    
    (var-set request-nonce request-id)
    (ok request-id)
  )
)

;; Allocate shelter spot to requester
(define-public (allocate-shelter-spot (request-id uint) (shelter-id uint))
  (let
    (
      (request (unwrap! (map-get? allocation-requests { request-id: request-id }) err-request-not-found))
      (shelter (unwrap! (map-get? shelters { shelter-id: shelter-id }) err-shelter-not-found))
      (available-spots (- (get max-capacity shelter) (get current-occupancy shelter)))
      (token-id (+ (var-get token-nonce) u1))
      (stats (unwrap! (map-get? shelter-stats { shelter-id: shelter-id }) err-shelter-not-found))
    )
    (asserts! (or
      (is-eq tx-sender (get operator shelter))
      (is-eq tx-sender (var-get system-admin))
    ) err-not-authorized)
    (asserts! (get active shelter) err-shelter-inactive)
    (asserts! (>= available-spots (get party-size request)) err-shelter-full)
    
    ;; Create allocation token
    (map-set shelter-tokens
      { token-id: token-id }
      {
        evacuee: (get requester request),
        shelter-id: shelter-id,
        issued-at: burn-block-height,
        valid: true,
        priority-level: (get priority-level request),
        party-size: (get party-size request),
        checked-in: false,
        checked-in-at: u0
      }
    )
    
    ;; Update evacuee token mapping
    (map-set evacuee-tokens
      { evacuee: (get requester request) }
      { token-id: token-id, has-token: true }
    )
    
    ;; Update request status
    (map-set allocation-requests
      { request-id: request-id }
      (merge request { status: "allocated", allocated-shelter: (some shelter-id) })
    )
    
    ;; Update evacuee request tracking
    (map-set evacuee-requests
      { evacuee: (get requester request) }
      { request-id: request-id, pending: false }
    )
    
    ;; Update shelter occupancy
    (map-set shelters
      { shelter-id: shelter-id }
      (merge shelter {
        current-occupancy: (+ (get current-occupancy shelter) (get party-size request)),
        last-updated: burn-block-height
      })
    )
    
    ;; Update statistics
    (map-set shelter-stats
      { shelter-id: shelter-id }
      (merge stats {
        total-served: (+ (get total-served stats) u1),
        last-allocation: burn-block-height
      })
    )
    
    (var-set token-nonce token-id)
    (var-set total-occupied (+ (var-get total-occupied) (get party-size request)))
    (ok token-id)
  )
)

;; Check in to shelter with token
(define-public (check-in-to-shelter (token-id uint))
  (let
    (
      (token (unwrap! (map-get? shelter-tokens { token-id: token-id }) err-token-not-found))
    )
    (asserts! (is-eq tx-sender (get evacuee token)) err-not-authorized)
    (asserts! (get valid token) err-token-already-used)
    (asserts! (not (get checked-in token)) err-token-already-used)
    
    (ok (map-set shelter-tokens
      { token-id: token-id }
      (merge token { checked-in: true, checked-in-at: burn-block-height })
    ))
  )
)

;; Release shelter spot when evacuee departs
(define-public (release-shelter-spot (token-id uint))
  (let
    (
      (token (unwrap! (map-get? shelter-tokens { token-id: token-id }) err-token-not-found))
      (shelter (unwrap! (map-get? shelters { shelter-id: (get shelter-id token) }) err-shelter-not-found))
      (stats (unwrap! (map-get? shelter-stats { shelter-id: (get shelter-id token) }) err-shelter-not-found))
      (stay-duration (- burn-block-height (get issued-at token)))
    )
    (asserts! (or
      (is-eq tx-sender (get evacuee token))
      (is-eq tx-sender (get operator shelter))
      (is-eq tx-sender (var-get system-admin))
    ) err-not-authorized)
    (asserts! (get valid token) err-token-already-used)
    
    ;; Invalidate token
    (map-set shelter-tokens
      { token-id: token-id }
      (merge token { valid: false })
    )
    
    ;; Clear evacuee token
    (map-delete evacuee-tokens { evacuee: (get evacuee token) })
    
    ;; Update shelter occupancy
    (map-set shelters
      { shelter-id: (get shelter-id token) }
      (merge shelter {
        current-occupancy: (- (get current-occupancy shelter) (get party-size token)),
        last-updated: burn-block-height
      })
    )
    
    ;; Update statistics
    (map-set shelter-stats
      { shelter-id: (get shelter-id token) }
      (merge stats {
        total-releases: (+ (get total-releases stats) u1),
        avg-stay-duration: (/ (+ (* (get avg-stay-duration stats) (get total-releases stats)) stay-duration)
                               (+ (get total-releases stats) u1))
      })
    )
    
    (var-set total-occupied (- (var-get total-occupied) (get party-size token)))
    (ok true)
  )
)

;; Transfer token to another evacuee
(define-public (transfer-token (token-id uint) (recipient principal))
  (let
    (
      (token (unwrap! (map-get? shelter-tokens { token-id: token-id }) err-token-not-found))
    )
    (asserts! (is-eq tx-sender (get evacuee token)) err-not-authorized)
    (asserts! (get valid token) err-token-already-used)
    (asserts! (is-none (map-get? evacuee-tokens { evacuee: recipient })) err-already-allocated)
    
    ;; Update token owner
    (map-set shelter-tokens
      { token-id: token-id }
      (merge token { evacuee: recipient })
    )
    
    ;; Remove from sender
    (map-delete evacuee-tokens { evacuee: tx-sender })
    
    ;; Add to recipient
    (map-set evacuee-tokens
      { evacuee: recipient }
      { token-id: token-id, has-token: true }
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get shelter information
(define-read-only (get-shelter-info (shelter-id uint))
  (ok (map-get? shelters { shelter-id: shelter-id }))
)

;; Get available capacity for a shelter
(define-read-only (get-available-capacity (shelter-id uint))
  (match (map-get? shelters { shelter-id: shelter-id })
    shelter (ok (- (get max-capacity shelter) (get current-occupancy shelter)))
    err-shelter-not-found
  )
)

;; Get token details
(define-read-only (get-token-details (token-id uint))
  (ok (map-get? shelter-tokens { token-id: token-id }))
)

;; Get evacuee's current token
(define-read-only (get-evacuee-token (evacuee principal))
  (ok (map-get? evacuee-tokens { evacuee: evacuee }))
)

;; Get request status
(define-read-only (get-request-status (request-id uint))
  (ok (map-get? allocation-requests { request-id: request-id }))
)

;; Get evacuee's request
(define-read-only (get-evacuee-request (evacuee principal))
  (ok (map-get? evacuee-requests { evacuee: evacuee }))
)

;; Get shelter statistics
(define-read-only (get-shelter-stats (shelter-id uint))
  (ok (map-get? shelter-stats { shelter-id: shelter-id }))
)

;; Get system statistics
(define-read-only (get-system-stats)
  (ok {
    total-shelters: (var-get total-shelters),
    total-capacity: (var-get total-capacity),
    total-occupied: (var-get total-occupied),
    available-spots: (- (var-get total-capacity) (var-get total-occupied)),
    emergency-mode: (var-get emergency-mode)
  })
)

;; Check if operator is authorized
(define-read-only (is-authorized-operator (operator principal))
  (match (map-get? shelter-operators { operator: operator })
    info (ok (get authorized info))
    (ok false)
  )
)

;; Get total number of shelters
(define-read-only (get-total-shelters)
  (ok (var-get total-shelters))
)

;; Get current shelter nonce
(define-read-only (get-shelter-nonce)
  (ok (var-get shelter-nonce))
)

;; Get current token nonce
(define-read-only (get-token-nonce)
  (ok (var-get token-nonce))
)

;; Get system admin
(define-read-only (get-system-admin)
  (ok (var-get system-admin))
)

;; Check emergency mode status
(define-read-only (is-emergency-mode)
  (ok (var-get emergency-mode))
)

;; title: shelter-allocation
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

