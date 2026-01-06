;; Social Housing Lottery System
;; A transparent blockchain-based system for selecting low-income housing beneficiaries

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-applied (err u102))
(define-constant err-invalid-income (err u103))
(define-constant err-lottery-not-found (err u104))
(define-constant err-lottery-not-active (err u105))
(define-constant err-lottery-already-drawn (err u106))
(define-constant err-not-enough-applicants (err u107))
(define-constant err-already-winner (err u108))
(define-constant err-not-winner (err u109))
(define-constant err-deadline-passed (err u110))
(define-constant err-unit-not-available (err u111))
(define-constant err-invalid-round (err u112))
(define-constant err-already-accepted (err u113))
(define-constant err-paused (err u114))

;; Data Variables
(define-data-var income-threshold uint u50000)
(define-data-var lottery-counter uint u0)
(define-data-var admin principal contract-owner)
(define-data-var system-paused bool false)
(define-data-var total-applicants uint u0)
(define-data-var total-winners uint u0)

;; Data Maps
(define-map applicants
  principal
  {
    full-name: (string-ascii 100),
    annual-income: uint,
    family-size: uint,
    application-date: uint,
    is-active: bool,
    verification-status: (string-ascii 20)
  }
)

(define-map lottery-rounds
  uint
  {
    round-name: (string-ascii 100),
    available-units: uint,
    winners-selected: uint,
    start-block: uint,
    end-block: uint,
    draw-block: uint,
    is-drawn: bool,
    is-active: bool,
    min-family-size: uint,
    max-income-override: uint
  }
)

(define-map lottery-participants
  { round-id: uint, participant: principal }
  {
    entry-block: uint,
    lottery-number: uint,
    is-eligible: bool
  }
)

(define-map lottery-winners
  { round-id: uint, winner: principal }
  {
    selection-block: uint,
    winning-number: uint,
    unit-assigned: uint,
    acceptance-deadline: uint,
    has-accepted: bool,
    acceptance-block: uint
  }
)

(define-map housing-units
  uint
  {
    unit-address: (string-ascii 200),
    unit-type: (string-ascii 50),
    bedrooms: uint,
    is-available: bool,
    assigned-round: uint,
    assigned-winner: (optional principal)
  }
)

(define-map applicant-participation
  { applicant: principal, round-id: uint }
  { participated: bool }
)

(define-map round-applicant-list
  { round-id: uint, index: uint }
  { applicant: principal }
)

(define-map round-applicant-count
  uint
  { count: uint }
)

;; Private Functions
(define-private (is-admin (caller principal))
  (is-eq caller (var-get admin))
)

;; Public Functions

;; Submit application for housing lottery
(define-public (submit-application (name (string-ascii 100)) (income uint) (family-size uint))
  (let
    (
      (applicant tx-sender)
      (current-threshold (var-get income-threshold))
    )
    (asserts! (not (var-get system-paused)) err-paused)
    (asserts! (is-none (map-get? applicants applicant)) err-already-applied)
    (asserts! (<= income current-threshold) err-invalid-income)
    (map-set applicants applicant {
      full-name: name,
      annual-income: income,
      family-size: family-size,
      application-date: stacks-block-height,
      is-active: true,
      verification-status: "pending"
    })
    (var-set total-applicants (+ (var-get total-applicants) u1))
    (ok true)
  )
)

;; Update applicant verification status
(define-public (verify-applicant (applicant principal) (status (string-ascii 20)))
  (let
    (
      (applicant-data (unwrap! (map-get? applicants applicant) err-not-authorized))
    )
    (asserts! (is-admin tx-sender) err-owner-only)
    (map-set applicants applicant (merge applicant-data { verification-status: status }))
    (ok true)
  )
)

;; Create new lottery round
(define-public (create-lottery-round 
  (round-name (string-ascii 100))
  (units uint)
  (duration uint)
  (min-family uint)
  (max-income uint))
  (let
    (
      (new-round-id (+ (var-get lottery-counter) u1))
      (start stacks-block-height)
      (end (+ stacks-block-height duration))
    )
    (asserts! (is-admin tx-sender) err-owner-only)
    (asserts! (not (var-get system-paused)) err-paused)
    (map-set lottery-rounds new-round-id {
      round-name: round-name,
      available-units: units,
      winners-selected: u0,
      start-block: start,
      end-block: end,
      draw-block: u0,
      is-drawn: false,
      is-active: true,
      min-family-size: min-family,
      max-income-override: max-income
    })
    (map-set round-applicant-count new-round-id { count: u0 })
    (var-set lottery-counter new-round-id)
    (ok new-round-id)
  )
)

;; Join a lottery round
(define-public (join-lottery (round-id uint))
  (let
    (
      (applicant tx-sender)
      (applicant-data (unwrap! (map-get? applicants applicant) err-not-authorized))
      (round-data (unwrap! (map-get? lottery-rounds round-id) err-lottery-not-found))
      (already-participated (default-to false (get participated (map-get? applicant-participation { applicant: applicant, round-id: round-id }))))
      (current-count (get count (default-to { count: u0 } (map-get? round-applicant-count round-id))))
    )
    (asserts! (not (var-get system-paused)) err-paused)
    (asserts! (get is-active round-data) err-lottery-not-active)
    (asserts! (not (get is-drawn round-data)) err-lottery-already-drawn)
    (asserts! (< stacks-block-height (get end-block round-data)) err-deadline-passed)
    (asserts! (not already-participated) err-already-applied)
    (asserts! (get is-active applicant-data) err-not-authorized)
    (asserts! (is-eq (get verification-status applicant-data) "approved") err-not-authorized)
    (asserts! (>= (get family-size applicant-data) (get min-family-size round-data)) err-not-authorized)
    (asserts! (<= (get annual-income applicant-data) (get max-income-override round-data)) err-invalid-income)
    (map-set lottery-participants { round-id: round-id, participant: applicant } {
      entry-block: stacks-block-height,
      lottery-number: current-count,
      is-eligible: true
    })
    (map-set applicant-participation { applicant: applicant, round-id: round-id } { participated: true })
    (map-set round-applicant-list { round-id: round-id, index: current-count } { applicant: applicant })
    (map-set round-applicant-count round-id { count: (+ current-count u1) })
    (ok true)
  )
)

;; Draw lottery winners
(define-public (draw-lottery (round-id uint))
  (let
    (
      (round-data (unwrap! (map-get? lottery-rounds round-id) err-lottery-not-found))
      (applicant-count (get count (default-to { count: u0 } (map-get? round-applicant-count round-id))))
    )
    (asserts! (is-admin tx-sender) err-owner-only)
    (asserts! (get is-active round-data) err-lottery-not-active)
    (asserts! (not (get is-drawn round-data)) err-lottery-already-drawn)
    (asserts! (>= stacks-block-height (get end-block round-data)) err-lottery-not-active)
    (asserts! (>= applicant-count (get available-units round-data)) err-not-enough-applicants)
    (map-set lottery-rounds round-id (merge round-data {
      is-drawn: true,
      draw-block: stacks-block-height
    }))
    (ok true)
  )
)

;; Select winner for a lottery round
(define-public (select-winner (round-id uint) (winner-index uint))
  (let
    (
      (round-data (unwrap! (map-get? lottery-rounds round-id) err-lottery-not-found))
      (winner-applicant (get applicant (unwrap! (map-get? round-applicant-list { round-id: round-id, index: winner-index }) err-not-authorized)))
      (current-winners (get winners-selected round-data))
      (already-winner (is-some (map-get? lottery-winners { round-id: round-id, winner: winner-applicant })))
    )
    (asserts! (is-admin tx-sender) err-owner-only)
    (asserts! (get is-drawn round-data) err-lottery-not-active)
    (asserts! (not already-winner) err-already-winner)
    (asserts! (< current-winners (get available-units round-data)) err-not-authorized)
    (map-set lottery-winners { round-id: round-id, winner: winner-applicant } {
      selection-block: stacks-block-height,
      winning-number: winner-index,
      unit-assigned: u0,
      acceptance-deadline: (+ stacks-block-height u1440),
      has-accepted: false,
      acceptance-block: u0
    })
    (map-set lottery-rounds round-id (merge round-data {
      winners-selected: (+ current-winners u1)
    }))
    (var-set total-winners (+ (var-get total-winners) u1))
    (ok true)
  )
)

;; Accept housing assignment
(define-public (accept-housing (round-id uint))
  (let
    (
      (winner tx-sender)
      (winner-data (unwrap! (map-get? lottery-winners { round-id: round-id, winner: winner }) err-not-winner))
    )
    (asserts! (not (get has-accepted winner-data)) err-already-accepted)
    (asserts! (< stacks-block-height (get acceptance-deadline winner-data)) err-deadline-passed)
    (map-set lottery-winners { round-id: round-id, winner: winner } (merge winner-data {
      has-accepted: true,
      acceptance-block: stacks-block-height
    }))
    (ok true)
  )
)

;; Assign housing unit to winner
(define-public (assign-unit (round-id uint) (winner principal) (unit-id uint))
  (let
    (
      (winner-data (unwrap! (map-get? lottery-winners { round-id: round-id, winner: winner }) err-not-winner))
      (unit-data (unwrap! (map-get? housing-units unit-id) err-unit-not-available))
    )
    (asserts! (is-admin tx-sender) err-owner-only)
    (asserts! (get has-accepted winner-data) err-not-authorized)
    (asserts! (get is-available unit-data) err-unit-not-available)
    (map-set lottery-winners { round-id: round-id, winner: winner } (merge winner-data {
      unit-assigned: unit-id
    }))
    (map-set housing-units unit-id (merge unit-data {
      is-available: false,
      assigned-round: round-id,
      assigned-winner: (some winner)
    }))
    (ok true)
  )
)

;; Add housing unit to inventory
(define-public (add-housing-unit 
  (unit-id uint)
  (address (string-ascii 200))
  (unit-type (string-ascii 50))
  (bedrooms uint))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (map-set housing-units unit-id {
      unit-address: address,
      unit-type: unit-type,
      bedrooms: bedrooms,
      is-available: true,
      assigned-round: u0,
      assigned-winner: none
    })
    (ok true)
  )
)

;; Update income threshold
(define-public (update-income-threshold (new-threshold uint))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (var-set income-threshold new-threshold)
    (ok true)
  )
)

;; Pause system
(define-public (pause-system (paused bool))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (var-set system-paused paused)
    (ok true)
  )
)

;; Transfer admin rights
(define-public (transfer-admin (new-admin principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (var-set admin new-admin)
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-applicant (applicant principal))
  (map-get? applicants applicant)
)

(define-read-only (get-lottery-round (round-id uint))
  (map-get? lottery-rounds round-id)
)

(define-read-only (get-lottery-participant (round-id uint) (participant principal))
  (map-get? lottery-participants { round-id: round-id, participant: participant })
)

(define-read-only (get-lottery-winner (round-id uint) (winner principal))
  (map-get? lottery-winners { round-id: round-id, winner: winner })
)

(define-read-only (get-housing-unit (unit-id uint))
  (map-get? housing-units unit-id)
)

(define-read-only (get-income-threshold)
  (ok (var-get income-threshold))
)

(define-read-only (get-total-applicants)
  (ok (var-get total-applicants))
)

(define-read-only (get-total-winners)
  (ok (var-get total-winners))
)

(define-read-only (get-lottery-counter)
  (ok (var-get lottery-counter))
)

(define-read-only (get-admin)
  (ok (var-get admin))
)

(define-read-only (is-system-paused)
  (ok (var-get system-paused))
)

(define-read-only (get-round-participant-count (round-id uint))
  (ok (get count (default-to { count: u0 } (map-get? round-applicant-count round-id))))
)

(define-read-only (has-participated (applicant principal) (round-id uint))
  (ok (default-to false (get participated (map-get? applicant-participation { applicant: applicant, round-id: round-id }))))
)

(define-read-only (get-round-applicant-by-index (round-id uint) (index uint))
  (map-get? round-applicant-list { round-id: round-id, index: index })
)

;; title: housing-lottery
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

