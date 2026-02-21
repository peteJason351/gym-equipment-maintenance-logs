;; title: gym_equipment_maintenance_logs
;; version: 1.0.0
;; summary: Smart contract for Gym Equipment Maintenance Logs

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-EQUIPMENT-NOT-FOUND u405)

(define-data-var next-log-id uint u1)
(define-data-var contract-owner principal tx-sender)

(define-map equipment
  { equipment-id: uint }
  { name: (string-ascii 64), location: (string-ascii 64), status: (string-ascii 16), install-date: uint }
)

(define-map maintenance-logs
  { log-id: uint }
  { equipment-id: uint, technician: principal, log-date: uint, task-type: (string-ascii 32), notes: (string-ascii 256), cost: uint }
)

(define-map equipment-maintenance-count
  { equipment-id: uint }
  { count: uint }
)

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-maintenance-log (log-id uint))
  (map-get? maintenance-logs { log-id: log-id })
)

(define-read-only (get-equipment-maintenance-count (equipment-id uint))
  (default-to u0 (get count (map-get? equipment-maintenance-count { equipment-id: equipment-id })))
)

(define-public (register-equipment (equipment-id uint) (name (string-ascii 64)) (location (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (map-set equipment
      { equipment-id: equipment-id }
      { name: name, location: location, status: "active", install-date: burn-block-height }
    )
    (ok equipment-id)
  )
)

(define-public (log-maintenance (equipment-id uint) (task-type (string-ascii 32)) (notes (string-ascii 256)) (cost uint))
  (let
    (
      (log-id (var-get next-log-id))
      (equipment-data (map-get? equipment { equipment-id: equipment-id }))
      (current-count (default-to u0 (get count (map-get? equipment-maintenance-count { equipment-id: equipment-id }))))
    )
    (asserts! (is-some equipment-data) (err ERR-EQUIPMENT-NOT-FOUND))
    (map-set maintenance-logs
      { log-id: log-id }
      { equipment-id: equipment-id, technician: tx-sender, log-date: burn-block-height, task-type: task-type, notes: notes, cost: cost }
    )
    (map-set equipment-maintenance-count
      { equipment-id: equipment-id }
      { count: (+ current-count u1) }
    )
    (var-set next-log-id (+ log-id u1))
    (ok log-id)
  )
)

(define-public (update-equipment-status (equipment-id uint) (new-status (string-ascii 16)))
  (let
    (
      (equipment-data (map-get? equipment { equipment-id: equipment-id }))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (is-some equipment-data) (err ERR-EQUIPMENT-NOT-FOUND))
    (map-set equipment
      { equipment-id: equipment-id }
      { name: (get name (unwrap-panic equipment-data)), location: (get location (unwrap-panic equipment-data)), status: new-status, install-date: (get install-date (unwrap-panic equipment-data)) }
    )
    (ok new-status)
  )
)

(define-public (get-next-log-id)
  (ok (var-get next-log-id))
)
