;; title: noise-exposure-monitor
;; version: 1.0.0
;; summary: Occupational health platform for workplace noise exposure tracking
;; description: Manages noise level monitoring, employee exposure tracking, hearing protection compliance, and audiometric testing schedules

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-expired (err u105))
(define-constant err-compliance-violation (err u106))

;; OSHA standards - 85 dB for 8-hour exposure requires hearing conservation
(define-constant osha-action-level u85)
(define-constant osha-permissible-limit u90)
(define-constant max-decibels u140)
(define-constant standard-shift-minutes u480) ;; 8 hours

;; Data Variables
(define-data-var zone-nonce uint u0)
(define-data-var measurement-nonce uint u0)
(define-data-var test-nonce uint u0)
(define-data-var total-zones uint u0)
(define-data-var total-measurements uint u0)
(define-data-var compliance-violations uint u0)

;; Data Maps

;; Work Zone Registry
(define-map work-zones
  uint
  {
    name: (string-ascii 100),
    threshold-db: uint,
    location: (string-ascii 100),
    status: (string-ascii 20),
    created-at: uint,
    total-measurements: uint
  }
)

;; Noise Measurements
(define-map noise-measurements
  uint
  {
    zone-id: uint,
    decibel-level: uint,
    recorded-by: principal,
    timestamp: uint,
    duration-minutes: uint,
    exceeds-threshold: bool
  }
)

;; Employee Exposure Records
(define-map employee-exposure
  { employee: principal, zone-id: uint }
  {
    total-exposure-minutes: uint,
    last-exposure-date: uint,
    cumulative-dose: uint,
    risk-level: (string-ascii 20),
    ppe-compliant: bool
  }
)

;; Hearing Protection Equipment Tracking
(define-map ppe-records
  { employee: principal, date: uint }
  {
    equipment-type: (string-ascii 50),
    zone-id: uint,
    issued-at: uint,
    verified: bool,
    verifier: principal
  }
)

;; Audiometric Test Schedule
(define-map audiometric-tests
  uint
  {
    employee: principal,
    test-type: (string-ascii 30),
    scheduled-date: uint,
    completed: bool,
    result-baseline: uint,
    result-current: uint,
    threshold-shift: bool,
    medical-referral: bool
  }
)

;; Employee Risk Profiles
(define-map employee-profiles
  principal
  {
    total-exposure-time: uint,
    high-risk-zones: uint,
    last-test-date: uint,
    next-test-due: uint,
    violations: uint,
    clearance-status: (string-ascii 20)
  }
)

;; Compliance Reports
(define-map compliance-records
  { zone-id: uint, period: uint }
  {
    total-employees: uint,
    compliant-employees: uint,
    violations: uint,
    average-exposure: uint,
    report-date: uint
  }
)

;; Public Functions

;; Register a new work zone with noise threshold
(define-public (register-zone (name (string-ascii 100)) (threshold-db uint) (location (string-ascii 100)))
  (let
    (
      (zone-id (+ (var-get zone-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= threshold-db u0) (<= threshold-db max-decibels)) err-invalid-input)
    (asserts! (> (len name) u0) err-invalid-input)
    
    (map-set work-zones zone-id
      {
        name: name,
        threshold-db: threshold-db,
        location: location,
        status: "active",
        created-at: stacks-block-height,
        total-measurements: u0
      }
    )
    
    (var-set zone-nonce zone-id)
    (var-set total-zones (+ (var-get total-zones) u1))
    (ok zone-id)
  )
)

;; Record a noise measurement in a specific zone
(define-public (record-measurement (zone-id uint) (decibel-level uint) (duration-minutes uint))
  (let
    (
      (measurement-id (+ (var-get measurement-nonce) u1))
      (zone (unwrap! (map-get? work-zones zone-id) err-not-found))
      (threshold (get threshold-db zone))
      (exceeds (>= decibel-level threshold))
    )
    (asserts! (is-some (map-get? work-zones zone-id)) err-not-found)
    (asserts! (<= decibel-level max-decibels) err-invalid-input)
    (asserts! (> duration-minutes u0) err-invalid-input)
    
    (map-set noise-measurements measurement-id
      {
        zone-id: zone-id,
        decibel-level: decibel-level,
        recorded-by: tx-sender,
        timestamp: stacks-block-height,
        duration-minutes: duration-minutes,
        exceeds-threshold: exceeds
      }
    )
    
    ;; Update zone statistics
    (map-set work-zones zone-id
      (merge zone { total-measurements: (+ (get total-measurements zone) u1) })
    )
    
    (var-set measurement-nonce measurement-id)
    (var-set total-measurements (+ (var-get total-measurements) u1))
    
    (ok measurement-id)
  )
)

;; Log employee exposure in a zone
(define-public (log-exposure (employee principal) (zone-id uint) (exposure-minutes uint))
  (let
    (
      (zone (unwrap! (map-get? work-zones zone-id) err-not-found))
      (current-exposure (default-to 
        { total-exposure-minutes: u0, last-exposure-date: u0, cumulative-dose: u0, risk-level: "low", ppe-compliant: false }
        (map-get? employee-exposure { employee: employee, zone-id: zone-id })
      ))
      (new-total (+ (get total-exposure-minutes current-exposure) exposure-minutes))
      (new-risk (calculate-risk-level new-total (get threshold-db zone)))
    )
    (asserts! (is-some (map-get? work-zones zone-id)) err-not-found)
    (asserts! (> exposure-minutes u0) err-invalid-input)
    
    (map-set employee-exposure { employee: employee, zone-id: zone-id }
      {
        total-exposure-minutes: new-total,
        last-exposure-date: stacks-block-height,
        cumulative-dose: (+ (get cumulative-dose current-exposure) (calculate-dose exposure-minutes (get threshold-db zone))),
        risk-level: new-risk,
        ppe-compliant: (get ppe-compliant current-exposure)
      }
    )
    
    ;; Update employee profile
    (update-employee-profile employee new-total)
    
    (ok true)
  )
)

;; Issue hearing protection equipment
(define-public (issue-ppe (employee principal) (equipment-type (string-ascii 50)) (zone-id uint))
  (begin
    (asserts! (is-some (map-get? work-zones zone-id)) err-not-found)
    (asserts! (> (len equipment-type) u0) err-invalid-input)
    
    (map-set ppe-records { employee: employee, date: stacks-block-height }
      {
        equipment-type: equipment-type,
        zone-id: zone-id,
        issued-at: stacks-block-height,
        verified: false,
        verifier: tx-sender
      }
    )
    
    (ok true)
  )
)

;; Verify PPE compliance for employee in zone
(define-public (verify-ppe-compliance (employee principal) (zone-id uint) (compliant bool))
  (let
    (
      (exposure-record (map-get? employee-exposure { employee: employee, zone-id: zone-id }))
    )
    (asserts! (is-some exposure-record) err-not-found)
    
    (map-set employee-exposure { employee: employee, zone-id: zone-id }
      (merge (unwrap-panic exposure-record) { ppe-compliant: compliant })
    )
    
    ;; Record violation if not compliant in high-risk zone
    (if (not compliant)
      (var-set compliance-violations (+ (var-get compliance-violations) u1))
      true
    )
    
    (ok compliant)
  )
)

;; Schedule audiometric test
(define-public (schedule-test (employee principal) (scheduled-date uint) (test-type (string-ascii 30)))
  (let
    (
      (test-id (+ (var-get test-nonce) u1))
    )
    (asserts! (>= scheduled-date stacks-block-height) err-invalid-input)
    (asserts! (> (len test-type) u0) err-invalid-input)
    
    (map-set audiometric-tests test-id
      {
        employee: employee,
        test-type: test-type,
        scheduled-date: scheduled-date,
        completed: false,
        result-baseline: u0,
        result-current: u0,
        threshold-shift: false,
        medical-referral: false
      }
    )
    
    (var-set test-nonce test-id)
    (ok test-id)
  )
)

;; Record audiometric test results
(define-public (record-test-results (test-id uint) (baseline uint) (current uint))
  (let
    (
      (test (unwrap! (map-get? audiometric-tests test-id) err-not-found))
      (shift-detected (>= (if (>= baseline current) (- baseline current) (- current baseline)) u10))
    )
    (asserts! (not (get completed test)) err-already-exists)
    (asserts! (<= baseline u100) err-invalid-input)
    (asserts! (<= current u100) err-invalid-input)
    
    (map-set audiometric-tests test-id
      (merge test {
        completed: true,
        result-baseline: baseline,
        result-current: current,
        threshold-shift: shift-detected,
        medical-referral: shift-detected
      })
    )
    
    ;; Update employee profile with test date
    (update-test-profile (get employee test) stacks-block-height)
    
    (ok shift-detected)
  )
)

;; Update zone status
(define-public (update-zone-status (zone-id uint) (new-status (string-ascii 20)))
  (let
    (
      (zone (unwrap! (map-get? work-zones zone-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? work-zones zone-id)) err-not-found)
    
    (map-set work-zones zone-id
      (merge zone { status: new-status })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get zone details
(define-read-only (get-zone (zone-id uint))
  (ok (map-get? work-zones zone-id))
)

;; Get measurement details
(define-read-only (get-measurement (measurement-id uint))
  (ok (map-get? noise-measurements measurement-id))
)

;; Get employee exposure in specific zone
(define-read-only (get-employee-exposure (employee principal) (zone-id uint))
  (ok (map-get? employee-exposure { employee: employee, zone-id: zone-id }))
)

;; Get employee profile
(define-read-only (get-employee-profile (employee principal))
  (ok (map-get? employee-profiles employee))
)

;; Get audiometric test
(define-read-only (get-test (test-id uint))
  (ok (map-get? audiometric-tests test-id))
)

;; Get contract statistics
(define-read-only (get-statistics)
  (ok {
    total-zones: (var-get total-zones),
    total-measurements: (var-get total-measurements),
    compliance-violations: (var-get compliance-violations),
    osha-action-level: osha-action-level
  })
)

;; Check if zone requires hearing protection
(define-read-only (requires-ppe (zone-id uint))
  (match (map-get? work-zones zone-id)
    zone (ok (>= (get threshold-db zone) osha-action-level))
    err-not-found
  )
)

;; Private Functions

;; Calculate risk level based on exposure
(define-private (calculate-risk-level (total-minutes uint) (zone-threshold uint))
  (if (>= zone-threshold osha-permissible-limit)
    (if (>= total-minutes u2400) ;; 40+ hours
      "critical"
      (if (>= total-minutes u960) ;; 16+ hours
        "high"
        "medium"
      )
    )
    (if (>= total-minutes u4800) ;; 80+ hours
      "medium"
      "low"
    )
  )
)

;; Calculate noise dose percentage
(define-private (calculate-dose (exposure-minutes uint) (noise-level uint))
  (if (>= noise-level osha-permissible-limit)
    (/ (* exposure-minutes u100) standard-shift-minutes)
    (/ (* exposure-minutes u50) standard-shift-minutes)
  )
)

;; Update employee profile
(define-private (update-employee-profile (employee principal) (new-exposure uint))
  (let
    (
      (current-profile (default-to
        { total-exposure-time: u0, high-risk-zones: u0, last-test-date: u0, next-test-due: u0, violations: u0, clearance-status: "active" }
        (map-get? employee-profiles employee)
      ))
    )
    (map-set employee-profiles employee
      (merge current-profile { total-exposure-time: (+ (get total-exposure-time current-profile) new-exposure) })
    )
    true
  )
)

;; Update test profile
(define-private (update-test-profile (employee principal) (test-date uint))
  (let
    (
      (current-profile (default-to
        { total-exposure-time: u0, high-risk-zones: u0, last-test-date: u0, next-test-due: u0, violations: u0, clearance-status: "active" }
        (map-get? employee-profiles employee)
      ))
    )
    (map-set employee-profiles employee
      (merge current-profile {
        last-test-date: test-date,
        next-test-due: (+ test-date u52560) ;; Approximately 1 year in blocks
      })
    )
    true
  )
)

