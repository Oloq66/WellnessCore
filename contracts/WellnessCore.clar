;; WellnessCore - Health and fitness achievement rewards platform
(define-data-var wellness-coordinator principal tx-sender)
(define-data-var total-wellness-points uint u0)
(define-data-var vitality-coefficient uint u40) ;; coefficient per wellness milestone
(define-data-var last-health-assessment uint u0)

(define-map fitness-achievements principal uint)
(define-map wellness-programs principal (string-utf8 64))
(define-map certified-programs (string-utf8 64) bool)

;; Error codes
(define-constant err-unauthorized-coordinator (err u6500))
(define-constant err-coordinator-already-registered (err u6501))
(define-constant err-invalid-wellness-points (err u6502))
(define-constant err-no-vitality-rewards (err u6503))
(define-constant err-no-fitness-achievements (err u6504))
(define-constant err-invalid-program-type (err u6505))
(define-constant err-program-not-certified (err u6506))

;; Verify wellness coordinator
(define-private (is-wellness-coordinator (caller principal))
  (begin
    (asserts! (is-eq caller (var-get wellness-coordinator)) err-unauthorized-coordinator)
    (ok true)))

;; Initialize wellness achievement platform
(define-public (launch-wellness-platform (coordinator principal))
  (begin
    (asserts! (is-none (map-get? fitness-achievements coordinator)) err-coordinator-already-registered)
    (var-set wellness-coordinator coordinator)
    (ok "WellnessCore health achievement platform launched")))

;; Certify wellness program for tracking
(define-public (certify-wellness-program (program (string-utf8 64)))
  (begin
    (try! (is-wellness-coordinator tx-sender))
    (asserts! (> (len program) u0) err-invalid-program-type)
    (map-set certified-programs program true)
    (ok "Wellness program certified for achievement tracking")))

;; Record fitness achievement progress
(define-public (record-fitness-achievement (wellness-points uint) (program (string-utf8 64)))
  (begin
    (asserts! (> wellness-points u0) err-invalid-wellness-points)
    (asserts! (default-to false (map-get? certified-programs program)) err-program-not-certified)
    
    (let ((current-achievements (default-to u0 (map-get? fitness-achievements tx-sender))))
      (map-set fitness-achievements tx-sender (+ current-achievements wellness-points))
      (map-set wellness-programs tx-sender program)
      (var-set total-wellness-points (+ (var-get total-wellness-points) wellness-points))
      (ok (+ current-achievements wellness-points)))))

;; Conduct health vitality assessment
(define-public (conduct-vitality-assessment)
  (begin
    (try! (is-wellness-coordinator tx-sender))
    (let ((current-assessment (+ (var-get last-health-assessment) u1))
          (total-points (var-get total-wellness-points)))
      (asserts! (> total-points (var-get last-health-assessment)) err-no-vitality-rewards)
      
      (let ((vitality-reward-pool (* (var-get vitality-coefficient) total-points)))
        (var-set last-health-assessment current-assessment)
        (ok vitality-reward-pool)))))

;; Complete wellness certification and claim vitality rewards
(define-public (complete-wellness-certification)
  (begin
    (let ((achievement-points (default-to u0 (map-get? fitness-achievements tx-sender))))
      (asserts! (> achievement-points u0) err-no-fitness-achievements)
      
      (let ((total-points (var-get total-wellness-points))
            (base-vitality-rewards (* (var-get vitality-coefficient) achievement-points))
            (wellness-ratio (/ (* achievement-points u100000) total-points)))
        
        (let ((final-vitality-rewards (/ (* wellness-ratio base-vitality-rewards) u100000)))
          (map-delete fitness-achievements tx-sender)
          (map-delete wellness-programs tx-sender)
          (var-set total-wellness-points (- (var-get total-wellness-points) achievement-points))
          (ok (+ achievement-points final-vitality-rewards)))))))

;; Read-only functions
(define-read-only (get-fitness-achievements (participant principal))
  (default-to u0 (map-get? fitness-achievements participant)))

(define-read-only (get-wellness-program (participant principal))
  (map-get? wellness-programs participant))

(define-read-only (get-total-wellness-points)
  (var-get total-wellness-points))

(define-read-only (is-program-certified (program (string-utf8 64)))
  (default-to false (map-get? certified-programs program)))
