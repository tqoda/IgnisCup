;; IgnisCup Racing Championship Smart Contract
;; High-speed racing tournaments where drivers compete for glory and STX prize money
;; Ignis = Fire, Flame of Competition

;; ===========================================
;; IGNISCUP CONSTANTS
;; ===========================================

(define-constant race-director tx-sender)
(define-constant err-director-only (err u100))
(define-constant err-race-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-race-finished (err u103))
(define-constant err-insufficient-entry-fee (err u104))
(define-constant err-race-not-concluded (err u105))
(define-constant err-invalid-race (err u106))
(define-constant err-no-winnings-to-claim (err u107))
;; Constants for additional racing errors
(define-constant err-invalid-track (err u400))
(define-constant err-invalid-racing-line (err u401))
(define-constant err-invalid-race-duration (err u402))
(define-constant err-empty-racing-line (err u403))
(define-constant err-already-scored (err u404))
(define-constant err-performance-already-evaluated (err u405))
(define-constant err-invalid-registration-fee (err u406))
(define-constant err-insufficient-prize-fund (err u407))

;; ===========================================
;; IGNISCUP VARIABLES
;; ===========================================

(define-data-var next-race-id uint u1)
(define-data-var registration-fee uint u1000000) ;; 1 STX registration fee in microSTX
(define-data-var prize-fund uint u0)

;; ===========================================
;; IGNISCUP MAPS
;; ===========================================

(define-map igniscup-tournaments 
  { race-id: uint }
  {
    track-challenge: (string-ascii 200),
    optimal-racing-line: (string-ascii 100),
    track-owner: principal,
    green-flag-block: uint,
    checkered-flag-block: uint,
    prize-pool: uint,
    registered-drivers: uint,
    winning-drivers: uint,
    is-concluded: bool,
    is-scored: bool
  }
)

(define-map driver-performances
  { race-id: uint, driver: principal }
  { 
    racing-line: (string-ascii 100),
    registered-at: uint,
    is-winner: (optional bool),
    winnings-claimed: bool
  }
)

(define-map race-champions
  { race-id: uint }
  { 
    winners: (list 100 principal),
    winnings-per-winner: uint
  }
)

(define-map driver-careers
  { driver: principal }
  {
    races-entered: uint,
    races-won: uint,
    total-winnings: uint,
    winning-streak: uint,
    championship-streak: uint
  }
)

;; ===========================================
;; IGNISCUP READ-ONLY FUNCTIONS
;; ===========================================

(define-read-only (get-igniscup-tournament (race-id uint))
  (map-get? igniscup-tournaments { race-id: race-id })
)

(define-read-only (get-race-info (race-id uint))
  (match (get-igniscup-tournament race-id)
    race-data (some {
      track-challenge: (get track-challenge race-data),
      track-owner: (get track-owner race-data),
      checkered-flag-block: (get checkered-flag-block race-data),
      prize-pool: (get prize-pool race-data),
      registered-drivers: (get registered-drivers race-data),
      is-concluded: (get is-concluded race-data)
    })
    none
  )
)

(define-read-only (get-driver-performance (race-id uint) (driver principal))
  (map-get? driver-performances { race-id: race-id, driver: driver })
)

(define-read-only (get-race-champions (race-id uint))
  (map-get? race-champions { race-id: race-id })
)

(define-read-only (get-driver-career (driver principal))
  (default-to 
    { races-entered: u0, races-won: u0, total-winnings: u0, winning-streak: u0, championship-streak: u0 }
    (map-get? driver-careers { driver: driver })
  )
)

(define-read-only (get-current-race-id)
  (- (var-get next-race-id) u1)
)

(define-read-only (get-next-race-id)
  (var-get next-race-id)
)

(define-read-only (get-registration-fee)
  (var-get registration-fee)
)

(define-read-only (get-prize-fund)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-race-active (race-id uint))
  (match (get-igniscup-tournament race-id)
    race-data (and 
      (>= stacks-block-height (get green-flag-block race-data))
      (< stacks-block-height (get checkered-flag-block race-data))
      (not (get is-concluded race-data))
    )
    false
  )
)

(define-read-only (can-claim-winnings (race-id uint) (driver principal))
  (match (get-driver-performance race-id driver)
    performance-data (and
      (is-some (get is-winner performance-data))
      (is-eq (unwrap-panic (get is-winner performance-data)) true)
      (not (get winnings-claimed performance-data))
    )
    false
  )
)

;; ===========================================
;; IGNISCUP PRIVATE FUNCTIONS
;; ===========================================

(define-private (update-driver-career (driver principal) (won bool) (winnings uint))
  (let ((current-career (get-driver-career driver)))
    (let ((new-streak (if won (+ (get winning-streak current-career) u1) u0)))
      (map-set driver-careers
        { driver: driver }
        {
          races-entered: (+ (get races-entered current-career) u1),
          races-won: (if won (+ (get races-won current-career) u1) (get races-won current-career)),
          total-winnings: (+ (get total-winnings current-career) winnings),
          winning-streak: new-streak,
          championship-streak: (if (> new-streak (get championship-streak current-career)) 
                               new-streak 
                               (get championship-streak current-career))
        }
      )
    )
  )
)

(define-private (determine-race-winners (race-id uint))
  (match (get-igniscup-tournament race-id)
    race-data (begin
      (map-set igniscup-tournaments
        { race-id: race-id }
        (merge race-data { is-scored: true })
      )
      true
    )
    false
  )
)

(define-private (racing-line-matches (line1 (string-ascii 100)) (line2 (string-ascii 100)))
  (is-eq line1 line2)
)

;; ===========================================
;; IGNISCUP PUBLIC FUNCTIONS
;; ===========================================

(define-public (setup-igniscup-tournament (track-challenge (string-ascii 200)) (optimal-racing-line (string-ascii 100)) (race-duration-blocks uint))
  (let ((race-id (var-get next-race-id)))
    (asserts! (> race-duration-blocks u0) err-invalid-race-duration)
    (asserts! (> (len track-challenge) u0) err-invalid-track)
    (asserts! (> (len optimal-racing-line) u0) err-invalid-racing-line)
    
    ;; Track owner contributes initial prize money
    (try! (stx-transfer? (var-get registration-fee) tx-sender (as-contract tx-sender)))
    
    ;; Setup the tournament
    (map-set igniscup-tournaments
      { race-id: race-id }
      {
        track-challenge: track-challenge,
        optimal-racing-line: optimal-racing-line,
        track-owner: tx-sender,
        green-flag-block: stacks-block-height,
        checkered-flag-block: (+ stacks-block-height race-duration-blocks),
        prize-pool: (var-get registration-fee),
        registered-drivers: u0,
        winning-drivers: u0,
        is-concluded: false,
        is-scored: false
      }
    )
    
    ;; Increment race counter
    (var-set next-race-id (+ race-id u1))
    
    (ok race-id)
  )
)

(define-public (register-for-race (race-id uint) (racing-line (string-ascii 100)))
  (let ((race-data (unwrap! (get-igniscup-tournament race-id) err-race-not-found)))
    ;; Validate race is active
    (asserts! (is-race-active race-id) err-race-finished)
    (asserts! (is-none (get-driver-performance race-id tx-sender)) err-already-registered)
    (asserts! (> (len racing-line) u0) err-empty-racing-line)
    
    ;; Driver pays registration fee
    (try! (stx-transfer? (var-get registration-fee) tx-sender (as-contract tx-sender)))
    
    ;; Update race prize pool and driver count
    (map-set igniscup-tournaments
      { race-id: race-id }
      (merge race-data { 
        prize-pool: (+ (get prize-pool race-data) (var-get registration-fee)),
        registered-drivers: (+ (get registered-drivers race-data) u1)
      })
    )
    
    ;; Record driver's performance
    (map-set driver-performances
      { race-id: race-id, driver: tx-sender }
      { 
        racing-line: racing-line, 
        registered-at: stacks-block-height,
        is-winner: none,
        winnings-claimed: false
      }
    )
    
    (ok true)
  )
)

(define-public (conclude-igniscup-tournament (race-id uint))
  (let ((race-data (unwrap! (get-igniscup-tournament race-id) err-race-not-found)))
    (asserts! (>= stacks-block-height (get checkered-flag-block race-data)) err-race-not-concluded)
    (asserts! (not (get is-concluded race-data)) err-race-finished)
    
    ;; Mark race as concluded
    (map-set igniscup-tournaments
      { race-id: race-id }
      (merge race-data { is-concluded: true })
    )
    
    ;; Determine race winners
    (determine-race-winners race-id)
    
    (ok true)
  )
)

(define-public (score-igniscup-tournament (race-id uint))
  (let ((race-data (unwrap! (get-igniscup-tournament race-id) err-race-not-found)))
    (asserts! (get is-concluded race-data) err-race-not-concluded)
    (asserts! (not (get is-scored race-data)) err-already-scored)
    
    (map-set igniscup-tournaments
      { race-id: race-id }
      (merge race-data { is-scored: true })
    )
    
    (ok true)
  )
)

(define-public (evaluate-driver-performance (race-id uint) (driver principal))
  (let (
    (race-data (unwrap! (get-igniscup-tournament race-id) err-race-not-found))
    (performance-data (unwrap! (get-driver-performance race-id driver) err-race-not-found))
  )
    (asserts! (get is-concluded race-data) err-race-not-concluded)
    (asserts! (is-none (get is-winner performance-data)) err-performance-already-evaluated)
    
    ;; Evaluate if performance is winning
    (let ((is-winner (racing-line-matches (get racing-line performance-data) (get optimal-racing-line race-data))))
      ;; Update performance record with winner status
      (map-set driver-performances
        { race-id: race-id, driver: driver }
        (merge performance-data { is-winner: (some is-winner) })
      )
      
      ;; Update driver career
      (update-driver-career driver is-winner u0)
      
      (ok is-winner)
    )
  )
)

(define-public (claim-winnings (race-id uint))
  (let (
    (race-data (unwrap! (get-igniscup-tournament race-id) err-race-not-found))
    (performance-data (unwrap! (get-driver-performance race-id tx-sender) err-race-not-found))
  )
    (asserts! (get is-scored race-data) err-race-not-concluded)
    (asserts! (can-claim-winnings race-id tx-sender) err-no-winnings-to-claim)
    
    ;; Calculate winnings amount
    (let (
      (total-prize (get prize-pool race-data))
      (drivers (get registered-drivers race-data))
      (winnings-amount (if (> drivers u0) (/ total-prize u2) u0))
    )
      
      ;; Transfer winnings to winner
      (try! (as-contract (stx-transfer? winnings-amount tx-sender tx-sender)))
      
      ;; Mark winnings as claimed
      (map-set driver-performances
        { race-id: race-id, driver: tx-sender }
        (merge performance-data { winnings-claimed: true })
      )
      
      ;; Update driver career with winnings
      (let ((current-career (get-driver-career tx-sender)))
        (map-set driver-careers
          { driver: tx-sender }
          (merge current-career { 
            total-winnings: (+ (get total-winnings current-career) winnings-amount) 
          })
        )
      )
      
      (ok winnings-amount)
    )
  )
)

;; ===========================================
;; RACE DIRECTOR FUNCTIONS
;; ===========================================

(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender race-director) err-director-only)
    (asserts! (> new-fee u0) err-invalid-registration-fee)
    (var-set registration-fee new-fee)
    (ok true)
  )
)

(define-public (emergency-conclude-race (race-id uint))
  (begin
    (asserts! (is-eq tx-sender race-director) err-director-only)
    (asserts! (> race-id u0) err-invalid-race)
    (let ((race-data (unwrap! (get-igniscup-tournament race-id) err-race-not-found)))
      (map-set igniscup-tournaments
        { race-id: race-id }
        (merge race-data { is-concluded: true, is-scored: true })
      )
      (ok true)
    )
  )
)

(define-public (withdraw-prize-fund (amount uint))
  (begin
    (asserts! (is-eq tx-sender race-director) err-director-only)
    (let ((current-fund (stx-get-balance (as-contract tx-sender))))
      (asserts! (<= amount current-fund) err-insufficient-prize-fund)
      (try! (as-contract (stx-transfer? amount tx-sender race-director)))
      (ok amount)
    )
  )
)