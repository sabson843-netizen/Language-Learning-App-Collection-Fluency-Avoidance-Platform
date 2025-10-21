;; Pronunciation Perfectionism Silence Generator
;; A smart contract for practicing accent perfection for 6 months
;; without speaking to a single native speaker

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u201))
(define-constant ERR-INVALID-INPUT (err u202))
(define-constant ERR-SESSION-NOT-FOUND (err u203))
(define-constant ERR-USER-NOT-FOUND (err u204))
(define-constant ERR-ALREADY-EXISTS (err u205))
(define-constant ERR-CONFIDENCE-TOO-HIGH (err u206))

;; Data variables
(define-data-var session-counter uint u0)
(define-data-var total-practice-minutes uint u0)
(define-data-var perfectionism-threshold uint u95)
(define-data-var native-speaker-avoidance-bonus uint u50)

;; Data structures
(define-map practice-sessions
    { session-id: uint }
    {
        user: principal,
        duration-minutes: uint,
        phonetic-focus: (string-ascii 100),
        accuracy-score: uint,
        perfectionism-level: uint,
        anxiety-rating: uint,
        isolation-bonus: uint,
        timestamp: uint,
        session-type: (string-ascii 50)
    }
)

(define-map user-pronunciation-profiles
    { user: principal }
    {
        total-practice-time: uint,
        total-sessions: uint,
        average-accuracy: uint,
        perfectionism-score: uint,
        confidence-level: uint,
        anxiety-index: uint,
        days-without-native-speaker: uint,
        theoretical-phonetic-knowledge: uint,
        isolation-streak: uint,
        last-practice: uint
    }
)

(define-map phonetic-patterns
    { pattern-id: uint }
    {
        pattern-name: (string-ascii 100),
        difficulty-level: uint,
        repetition-requirement: uint,
        perfectionism-weight: uint,
        anxiety-factor: uint,
        isolation-bonus: uint
    }
)

(define-map user-phonetic-progress
    { user: principal, pattern-id: uint }
    {
        attempts: uint,
        best-accuracy: uint,
        average-accuracy: uint,
        practice-minutes: uint,
        perfectionism-attempts: uint,
        confidence-erosion: uint,
        last-practiced: uint
    }
)

(define-map confidence-inhibition-log
    { user: principal, date: uint }
    {
        starting-confidence: uint,
        ending-confidence: uint,
        anxiety-spikes: uint,
        perfectionism-events: uint,
        avoidance-behaviors: uint,
        isolation-score: uint
    }
)

(define-map native-speaker-avoidance-tracker
    { user: principal }
    {
        total-avoidance-days: uint,
        longest-streak: uint,
        current-streak: uint,
        opportunities-avoided: uint,
        excuses-generated: uint,
        isolation-rewards: uint,
        last-avoidance: uint
    }
)

;; Public functions

;; Log a pronunciation practice session
(define-public (log-practice-session
    (duration-minutes uint)
    (phonetic-focus (string-ascii 100))
    (accuracy-score uint)
    (anxiety-rating uint)
    (session-type (string-ascii 50))
)
    (let
        (
            (session-id (+ (var-get session-counter) u1))
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
            (perfectionism-level (calculate-perfectionism-level accuracy-score anxiety-rating))
            (isolation-bonus (var-get native-speaker-avoidance-bonus))
            (user tx-sender)
        )
        (asserts! (> duration-minutes u0) ERR-INVALID-INPUT)
        (asserts! (<= accuracy-score u100) ERR-INVALID-INPUT)
        (asserts! (<= anxiety-rating u10) ERR-INVALID-INPUT)
        
        ;; Store practice session
        (map-set practice-sessions
            { session-id: session-id }
            {
                user: user,
                duration-minutes: duration-minutes,
                phonetic-focus: phonetic-focus,
                accuracy-score: accuracy-score,
                perfectionism-level: perfectionism-level,
                anxiety-rating: anxiety-rating,
                isolation-bonus: isolation-bonus,
                timestamp: current-time,
                session-type: session-type
            }
        )
        
        ;; Update user pronunciation profile
        (let
            (
                (current-profile (default-to
                    {
                        total-practice-time: u0,
                        total-sessions: u0,
                        average-accuracy: u0,
                        perfectionism-score: u0,
                        confidence-level: u50,
                        anxiety-index: u0,
                        days-without-native-speaker: u0,
                        theoretical-phonetic-knowledge: u0,
                        isolation-streak: u0,
                        last-practice: current-time
                    }
                    (map-get? user-pronunciation-profiles { user: user })
                ))
                (new-total-sessions (+ (get total-sessions current-profile) u1))
                (new-total-time (+ (get total-practice-time current-profile) duration-minutes))
                (new-avg-accuracy (/ (+ (* (get average-accuracy current-profile) (get total-sessions current-profile)) accuracy-score) new-total-sessions))
                (perfectionism-boost (if (>= accuracy-score (var-get perfectionism-threshold)) u20 u5))
                (confidence-penalty (if (>= anxiety-rating u7) u10 u5))
            )
            (map-set user-pronunciation-profiles
                { user: user }
                {
                    total-practice-time: new-total-time,
                    total-sessions: new-total-sessions,
                    average-accuracy: new-avg-accuracy,
                    perfectionism-score: (+ (get perfectionism-score current-profile) perfectionism-boost),
                    confidence-level: (saturating-sub (get confidence-level current-profile) confidence-penalty),
                    anxiety-index: (+ (get anxiety-index current-profile) anxiety-rating),
                    days-without-native-speaker: (+ (get days-without-native-speaker current-profile) u1),
                    theoretical-phonetic-knowledge: (+ (get theoretical-phonetic-knowledge current-profile) u10),
                    isolation-streak: (+ (get isolation-streak current-profile) u1),
                    last-practice: current-time
                }
            )
        )
        
        (var-set session-counter session-id)
        (var-set total-practice-minutes (+ (var-get total-practice-minutes) duration-minutes))
        
        (ok session-id)
    )
)

;; Calculate perfectionism level based on accuracy and anxiety
(define-private (calculate-perfectionism-level (accuracy uint) (anxiety uint))
    (let
        (
            (accuracy-weight (* accuracy u2))
            (anxiety-weight (* anxiety u10))
            (perfectionism-base (+ accuracy-weight anxiety-weight))
        )
        (if (> perfectionism-base u200)
            u100
            (/ perfectionism-base u2)
        )
    )
)

;; Saturating subtraction to avoid underflow
(define-private (saturating-sub (a uint) (b uint))
    (if (>= a b)
        (- a b)
        u0
    )
)

;; Record native speaker avoidance event
(define-public (record-native-speaker-avoidance
    (excuse-type (string-ascii 100))
    (anxiety-level uint)
)
    (let
        (
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
            (user tx-sender)
            (avoidance-bonus (* anxiety-level u5))
        )
        (asserts! (<= anxiety-level u10) ERR-INVALID-INPUT)
        
        (let
            (
                (current-avoidance (default-to
                    {
                        total-avoidance-days: u0,
                        longest-streak: u0,
                        current-streak: u0,
                        opportunities-avoided: u0,
                        excuses-generated: u0,
                        isolation-rewards: u0,
                        last-avoidance: current-time
                    }
                    (map-get? native-speaker-avoidance-tracker { user: user })
                ))
                (new-streak (+ (get current-streak current-avoidance) u1))
                (new-longest (if (> new-streak (get longest-streak current-avoidance)) new-streak (get longest-streak current-avoidance)))
            )
            (map-set native-speaker-avoidance-tracker
                { user: user }
                {
                    total-avoidance-days: (+ (get total-avoidance-days current-avoidance) u1),
                    longest-streak: new-longest,
                    current-streak: new-streak,
                    opportunities-avoided: (+ (get opportunities-avoided current-avoidance) u1),
                    excuses-generated: (+ (get excuses-generated current-avoidance) u1),
                    isolation-rewards: (+ (get isolation-rewards current-avoidance) avoidance-bonus),
                    last-avoidance: current-time
                }
            )
        )
        
        (ok true)
    )
)

;; Add a new phonetic pattern for practice
(define-public (add-phonetic-pattern
    (pattern-name (string-ascii 100))
    (difficulty-level uint)
    (repetition-requirement uint)
    (perfectionism-weight uint)
)
    (let
        (
            (pattern-id (+ (var-get session-counter) u1000))
            (anxiety-factor (if (>= difficulty-level u8) u15 u5))
        )
        (asserts! (<= difficulty-level u10) ERR-INVALID-INPUT)
        (asserts! (> (len pattern-name) u0) ERR-INVALID-INPUT)
        
        (map-set phonetic-patterns
            { pattern-id: pattern-id }
            {
                pattern-name: pattern-name,
                difficulty-level: difficulty-level,
                repetition-requirement: repetition-requirement,
                perfectionism-weight: perfectionism-weight,
                anxiety-factor: anxiety-factor,
                isolation-bonus: u25
            }
        )
        
        (ok pattern-id)
    )
)

;; Track phonetic pattern practice progress
(define-public (track-phonetic-progress
    (pattern-id uint)
    (accuracy-achieved uint)
    (practice-duration uint)
)
    (let
        (
            (user tx-sender)
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
            (pattern-data (unwrap! (map-get? phonetic-patterns { pattern-id: pattern-id }) ERR-INVALID-INPUT))
        )
        (asserts! (<= accuracy-achieved u100) ERR-INVALID-INPUT)
        (asserts! (> practice-duration u0) ERR-INVALID-INPUT)
        
        (let
            (
                (current-progress (default-to
                    {
                        attempts: u0,
                        best-accuracy: u0,
                        average-accuracy: u0,
                        practice-minutes: u0,
                        perfectionism-attempts: u0,
                        confidence-erosion: u0,
                        last-practiced: current-time
                    }
                    (map-get? user-phonetic-progress { user: user, pattern-id: pattern-id })
                ))
                (new-attempts (+ (get attempts current-progress) u1))
                (new-best (if (> accuracy-achieved (get best-accuracy current-progress)) accuracy-achieved (get best-accuracy current-progress)))
                (new-avg (/ (+ (* (get average-accuracy current-progress) (get attempts current-progress)) accuracy-achieved) new-attempts))
                (perfectionism-attempt (if (>= accuracy-achieved (var-get perfectionism-threshold)) u1 u0))
                (confidence-loss (if (< accuracy-achieved u80) u3 u1))
            )
            (map-set user-phonetic-progress
                { user: user, pattern-id: pattern-id }
                {
                    attempts: new-attempts,
                    best-accuracy: new-best,
                    average-accuracy: new-avg,
                    practice-minutes: (+ (get practice-minutes current-progress) practice-duration),
                    perfectionism-attempts: (+ (get perfectionism-attempts current-progress) perfectionism-attempt),
                    confidence-erosion: (+ (get confidence-erosion current-progress) confidence-loss),
                    last-practiced: current-time
                }
            )
        )
        
        (ok true)
    )
)

;; Read-only functions

;; Get user pronunciation profile
(define-read-only (get-user-pronunciation-profile (user principal))
    (ok (map-get? user-pronunciation-profiles { user: user }))
)

;; Get practice session details
(define-read-only (get-practice-session (session-id uint))
    (ok (map-get? practice-sessions { session-id: session-id }))
)

;; Get user's native speaker avoidance statistics
(define-read-only (get-avoidance-stats (user principal))
    (ok (map-get? native-speaker-avoidance-tracker { user: user }))
)

;; Get phonetic pattern details
(define-read-only (get-phonetic-pattern (pattern-id uint))
    (ok (map-get? phonetic-patterns { pattern-id: pattern-id }))
)

;; Get user's progress on specific phonetic pattern
(define-read-only (get-user-phonetic-progress (user principal) (pattern-id uint))
    (ok (map-get? user-phonetic-progress { user: user, pattern-id: pattern-id }))
)

;; Get total practice statistics
(define-read-only (get-practice-statistics)
    (ok {
        total-sessions: (var-get session-counter),
        total-practice-minutes: (var-get total-practice-minutes),
        perfectionism-threshold: (var-get perfectionism-threshold),
        avoidance-bonus: (var-get native-speaker-avoidance-bonus)
    })
)

;; Calculate perfectionism level for external query
(define-read-only (get-perfectionism-level (user principal))
    (let
        (
            (profile (map-get? user-pronunciation-profiles { user: user }))
        )
        (match profile
            user-profile
                (ok (some {
                    perfectionism-score: (get perfectionism-score user-profile),
                    confidence-level: (get confidence-level user-profile),
                    anxiety-index: (get anxiety-index user-profile),
                    isolation-streak: (get isolation-streak user-profile)
                }))
                (ok none)
        )
    )
)

;; Admin functions

;; Update perfectionism threshold (admin only)
(define-public (update-perfectionism-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-threshold u100) ERR-INVALID-INPUT)
        (var-set perfectionism-threshold new-threshold)
        (ok true)
    )
)

;; Initialize contract with default settings
(define-public (initialize-pronunciation-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set perfectionism-threshold u95)
        (var-set native-speaker-avoidance-bonus u50)
        (ok true)
    )
)

