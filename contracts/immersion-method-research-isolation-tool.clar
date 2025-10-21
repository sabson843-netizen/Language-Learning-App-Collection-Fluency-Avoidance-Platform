;; Immersion Method Research Isolation Tool
;; A smart contract for tracking and analyzing language learning video research
;; without actually practicing the target language

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-VIDEO-NOT-FOUND (err u102))
(define-constant ERR-INVALID-INPUT (err u103))
(define-constant ERR-USER-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-EXISTS (err u105))

;; Data variables
(define-data-var video-counter uint u0)
(define-data-var total-research-hours uint u0)
(define-data-var theoretical-knowledge-multiplier uint u100)

;; Data structures
(define-map research-videos
    { video-id: uint }
    {
        title: (string-ascii 256),
        duration-minutes: uint,
        language: (string-ascii 50),
        category: (string-ascii 100),
        theoretical-points: uint,
        view-count: uint,
        added-by: principal,
        timestamp: uint
    }
)

(define-map user-research-profiles
    { user: principal }
    {
        total-videos-watched: uint,
        total-research-time: uint,
        theoretical-knowledge-points: uint,
        favorite-category: (string-ascii 100),
        research-level: uint,
        avoidance-score: uint,
        last-activity: uint
    }
)

(define-map user-video-progress
    { user: principal, video-id: uint }
    {
        completion-percentage: uint,
        notes-taken: uint,
        rewatched-count: uint,
        theoretical-understanding: uint,
        practical-application: uint,
        watched-timestamp: uint
    }
)

(define-map research-categories
    { category: (string-ascii 100) }
    {
        video-count: uint,
        total-duration: uint,
        complexity-level: uint,
        theoretical-value: uint,
        avoidance-factor: uint
    }
)

(define-map daily-research-log
    { user: principal, date: uint }
    {
        videos-watched: uint,
        research-minutes: uint,
        theoretical-points-earned: uint,
        procrastination-level: uint,
        analysis-depth: uint
    }
)

;; Public functions

;; Add a new research video to the database
(define-public (add-research-video
    (title (string-ascii 256))
    (duration-minutes uint)
    (language (string-ascii 50))
    (category (string-ascii 100))
    (theoretical-points uint)
)
    (let
        (
            (video-id (+ (var-get video-counter) u1))
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        )
        (asserts! (> (len title) u0) ERR-INVALID-INPUT)
        (asserts! (> duration-minutes u0) ERR-INVALID-INPUT)
        
        (map-set research-videos
            { video-id: video-id }
            {
                title: title,
                duration-minutes: duration-minutes,
                language: language,
                category: category,
                theoretical-points: theoretical-points,
                view-count: u0,
                added-by: tx-sender,
                timestamp: current-time
            }
        )
        
        ;; Update category statistics
        (match (map-get? research-categories { category: category })
            existing-category
                (map-set research-categories
                    { category: category }
                    {
                        video-count: (+ (get video-count existing-category) u1),
                        total-duration: (+ (get total-duration existing-category) duration-minutes),
                        complexity-level: (get complexity-level existing-category),
                        theoretical-value: (+ (get theoretical-value existing-category) theoretical-points),
                        avoidance-factor: (get avoidance-factor existing-category)
                    }
                )
                (map-set research-categories
                    { category: category }
                    {
                        video-count: u1,
                        total-duration: duration-minutes,
                        complexity-level: u5,
                        theoretical-value: theoretical-points,
                        avoidance-factor: u10
                    }
                )
        )
        
        (var-set video-counter video-id)
        (var-set total-research-hours (+ (var-get total-research-hours) duration-minutes))
        
        (ok video-id)
    )
)

;; Track user watching a research video
(define-public (track-video-viewing
    (video-id uint)
    (completion-percentage uint)
    (notes-taken uint)
    (theoretical-understanding uint)
)
    (let
        (
            (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
            (video-data (unwrap! (map-get? research-videos { video-id: video-id }) ERR-VIDEO-NOT-FOUND))
            (user tx-sender)
        )
        (asserts! (<= completion-percentage u100) ERR-INVALID-INPUT)
        (asserts! (<= theoretical-understanding u100) ERR-INVALID-INPUT)
        
        ;; Update video view count
        (map-set research-videos
            { video-id: video-id }
            (merge video-data { view-count: (+ (get view-count video-data) u1) })
        )
        
        ;; Update user video progress
        (map-set user-video-progress
            { user: user, video-id: video-id }
            {
                completion-percentage: completion-percentage,
                notes-taken: notes-taken,
                rewatched-count: u1,
                theoretical-understanding: theoretical-understanding,
                practical-application: u0,
                watched-timestamp: current-time
            }
        )
        
        ;; Update user research profile
        (let
            (
                (current-profile (default-to
                    {
                        total-videos-watched: u0,
                        total-research-time: u0,
                        theoretical-knowledge-points: u0,
                        favorite-category: "",
                        research-level: u1,
                        avoidance-score: u0,
                        last-activity: current-time
                    }
                    (map-get? user-research-profiles { user: user })
                ))
                (theoretical-points (get theoretical-points video-data))
                (bonus-points (* theoretical-points (var-get theoretical-knowledge-multiplier)))
                (research-time (get duration-minutes video-data))
            )
            (map-set user-research-profiles
                { user: user }
                {
                    total-videos-watched: (+ (get total-videos-watched current-profile) u1),
                    total-research-time: (+ (get total-research-time current-profile) research-time),
                    theoretical-knowledge-points: (+ (get theoretical-knowledge-points current-profile) bonus-points),
                    favorite-category: (get category video-data),
                    research-level: (calculate-research-level (+ (get theoretical-knowledge-points current-profile) bonus-points)),
                    avoidance-score: (+ (get avoidance-score current-profile) u10),
                    last-activity: current-time
                }
            )
        )
        
        (ok true)
    )
)

;; Calculate research level based on theoretical points
(define-private (calculate-research-level (points uint))
    (if (>= points u10000)
        u10
        (if (>= points u5000)
            u8
            (if (>= points u2000)
                u6
                (if (>= points u1000)
                    u4
                    (if (>= points u500)
                        u3
                        (if (>= points u100)
                            u2
                            u1
                        )
                    )
                )
            )
        )
    )
)

;; Get user research profile
(define-read-only (get-user-research-profile (user principal))
    (ok (map-get? user-research-profiles { user: user }))
)

;; Get video details
(define-read-only (get-research-video (video-id uint))
    (ok (map-get? research-videos { video-id: video-id }))
)

;; Get user video progress
(define-read-only (get-user-video-progress (user principal) (video-id uint))
    (ok (map-get? user-video-progress { user: user, video-id: video-id }))
)

;; Get total research statistics
(define-read-only (get-research-statistics)
    (ok {
        total-videos: (var-get video-counter),
        total-research-hours: (var-get total-research-hours),
        theoretical-multiplier: (var-get theoretical-knowledge-multiplier)
    })
)

;; Get category statistics
(define-read-only (get-category-stats (category (string-ascii 100)))
    (ok (map-get? research-categories { category: category }))
)

;; Update theoretical knowledge multiplier (admin only)
(define-public (update-theoretical-multiplier (new-multiplier uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set theoretical-knowledge-multiplier new-multiplier)
        (ok true)
    )
)

;; Get top researchers by theoretical points
(define-read-only (get-research-leaderboard-position (user principal))
    (let
        (
            (user-profile (map-get? user-research-profiles { user: user }))
        )
        (match user-profile
            profile
                (ok (some {
                    user: user,
                    theoretical-points: (get theoretical-knowledge-points profile),
                    research-level: (get research-level profile),
                    avoidance-score: (get avoidance-score profile),
                    videos-watched: (get total-videos-watched profile)
                }))
                (ok none)
        )
    )
)

;; Initialize contract
(define-public (initialize-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set theoretical-knowledge-multiplier u150)
        (ok true)
    )
)

