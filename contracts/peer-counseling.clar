;; peer-counseling
;; Counseling management contract for WellMind - handles session lifecycle, matching, and quality assurance
;; Provides advanced session management, dispute resolution, and peer support network features

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u200))
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-ALREADY-EXISTS (err u202))
(define-constant ERR-UNAUTHORIZED (err u203))
(define-constant ERR-INVALID-STATUS (err u204))
(define-constant ERR-SESSION-EXPIRED (err u205))
(define-constant ERR-DISPUTE-EXISTS (err u206))
(define-constant ERR-INVALID-RATING (err u207))
(define-constant ERR-COUNSELOR-UNAVAILABLE (err u208))
(define-constant ERR-INVALID-SPECIALTY (err u209))
(define-constant ERR-SESSION-ACTIVE (err u210))

;; Session and dispute constants
(define-constant MAX-SESSION-DURATION u2880) ;; 48 hours in blocks
(define-constant DISPUTE-WINDOW u1440) ;; 24 hours to file dispute
(define-constant COUNSELOR-RESPONSE-TIME u720) ;; 12 hours to respond to session
(define-constant MIN-REPUTATION-SCORE u50) ;; Minimum score to accept sessions
(define-constant EXCELLENCE-THRESHOLD u450) ;; Rating threshold for excellence bonus
(define-constant QUALITY-REVIEW_THRESHOLD u10) ;; Sessions before quality review

;; Data structures
(define-map counseling-sessions
  { session-id: uint }
  {
    client: principal,
    counselor: principal,
    specialty: (string-ascii 50),
    session-type: (string-ascii 30),
    duration-minutes: uint,
    privacy-level: (string-ascii 20),
    session-notes: (string-ascii 500),
    status: (string-ascii 20),
    created-at: uint,
    started-at: (optional uint),
    ended-at: (optional uint),
    last-updated: uint
  }
)

(define-map session-disputes
  { dispute-id: uint }
  {
    session-id: uint,
    complainant: principal,
    respondent: principal,
    dispute-type: (string-ascii 30),
    description: (string-ascii 300),
    evidence: (string-ascii 200),
    status: (string-ascii 20),
    filed-at: uint,
    resolved-at: (optional uint),
    resolution: (string-ascii 200),
    moderator: (optional principal)
  }
)

(define-map counselor-availability
  { counselor: principal }
  {
    is-online: bool,
    max-concurrent-sessions: uint,
    current-active-sessions: uint,
    preferred-specialties: (string-ascii 200),
    availability-hours: (string-ascii 50),
    last-active: uint,
    response-rate: uint
  }
)

(define-map session-feedback
  { session-id: uint, reviewer: principal }
  {
    overall-rating: uint,
    communication-rating: uint,
    helpfulness-rating: uint,
    professionalism-rating: uint,
    would-recommend: bool,
    detailed-feedback: (string-ascii 300),
    feedback-type: (string-ascii 20),
    submitted-at: uint
  }
)

(define-map quality-reviews
  { counselor: principal, review-id: uint }
  {
    reviewer: principal,
    review-period-start: uint,
    review-period-end: uint,
    sessions-reviewed: uint,
    average-quality-score: uint,
    improvement-areas: (string-ascii 200),
    commendations: (string-ascii 200),
    action-required: bool,
    completed-at: uint
  }
)

(define-map peer-support-groups
  { group-id: uint }
  {
    name: (string-ascii 50),
    focus-area: (string-ascii 50),
    facilitator: principal,
    member-count: uint,
    max-members: uint,
    is-active: bool,
    meeting-schedule: (string-ascii 100),
    created-at: uint
  }
)

(define-map group-memberships
  { group-id: uint, member: principal }
  {
    joined-at: uint,
    participation-score: uint,
    contributions: uint,
    is-active: bool
  }
)

;; Variables
(define-data-var next-session-id uint u1)
(define-data-var next-dispute-id uint u1)
(define-data-var next-review-id uint u1)
(define-data-var next-group-id uint u1)
(define-data-var total-disputes uint u0)
(define-data-var resolved-disputes uint u0)
(define-data-var active-counselors uint u0)
(define-data-var total-support-groups uint u0)

;; Session lifecycle management
(define-public (create-counseling-session (client principal) (counselor principal) (specialty (string-ascii 50))
                                          (session-type (string-ascii 30)) (duration-minutes uint))
  (let (
    (session-id (var-get next-session-id))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY) ;; Only called by main contract
    (asserts! (> (len specialty) u0) ERR-INVALID-SPECIALTY)
    (asserts! (> duration-minutes u0) ERR-INVALID-STATUS)
    
    ;; Check counselor availability
    (let (
      (availability (default-to {
        is-online: false,
        max-concurrent-sessions: u1,
        current-active-sessions: u0,
        preferred-specialties: "",
        availability-hours: "",
        last-active: u0,
        response-rate: u0
      } (map-get? counselor-availability { counselor: counselor })))
    )
      (asserts! (get is-online availability) ERR-COUNSELOR-UNAVAILABLE)
      (asserts! (< (get current-active-sessions availability) (get max-concurrent-sessions availability)) ERR-COUNSELOR-UNAVAILABLE)
    )
    
    ;; Create session record
    (map-set counseling-sessions
      { session-id: session-id }
      {
        client: client,
        counselor: counselor,
        specialty: specialty,
        session-type: session-type,
        duration-minutes: duration-minutes,
        privacy-level: "standard",
        session-notes: "",
        status: "scheduled",
        created-at: current-block,
        started-at: none,
        ended-at: none,
        last-updated: current-block
      }
    )
    
    ;; Update counselor active sessions
    (let (
      (availability (unwrap! (map-get? counselor-availability { counselor: counselor }) ERR-NOT-FOUND))
    )
      (map-set counselor-availability
        { counselor: counselor }
        (merge availability {
          current-active-sessions: (+ (get current-active-sessions availability) u1)
        })
      )
    )
    
    (var-set next-session-id (+ session-id u1))
    (ok session-id)
  )
)

(define-public (start-session (session-id uint))
  (let (
    (session (unwrap! (map-get? counseling-sessions { session-id: session-id }) ERR-NOT-FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (or (is-eq tx-sender (get client session)) (is-eq tx-sender (get counselor session))) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status session) "scheduled") ERR-INVALID-STATUS)
    
    (map-set counseling-sessions
      { session-id: session-id }
      (merge session {
        status: "active",
        started-at: (some current-block),
        last-updated: current-block
      })
    )
    (ok true)
  )
)

(define-public (end-session (session-id uint) (session-notes (string-ascii 500)))
  (let (
    (session (unwrap! (map-get? counseling-sessions { session-id: session-id }) ERR-NOT-FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (or (is-eq tx-sender (get client session)) (is-eq tx-sender (get counselor session))) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status session) "active") ERR-INVALID-STATUS)
    
    ;; End the session
    (map-set counseling-sessions
      { session-id: session-id }
      (merge session {
        status: "completed",
        ended-at: (some current-block),
        session-notes: session-notes,
        last-updated: current-block
      })
    )
    
    ;; Update counselor availability
    (let (
      (availability (unwrap! (map-get? counselor-availability { counselor: (get counselor session) }) ERR-NOT-FOUND))
    )
      (map-set counselor-availability
        { counselor: (get counselor session) }
        (merge availability {
          current-active-sessions: (- (get current-active-sessions availability) u1),
          last-active: current-block
        })
      )
    )
    
    (ok true)
  )
)

;; Counselor availability management
(define-public (set-counselor-availability (is-online bool) (max-concurrent uint) (preferred-specialties (string-ascii 200))
                                           (availability-hours (string-ascii 50)))
  (let (
    (counselor tx-sender)
    (current-block stacks-block-height)
    (existing-availability (map-get? counselor-availability { counselor: counselor }))
  )
    (match existing-availability
      some-availability (map-set counselor-availability
                          { counselor: counselor }
                          (merge some-availability {
                            is-online: is-online,
                            max-concurrent-sessions: max-concurrent,
                            preferred-specialties: preferred-specialties,
                            availability-hours: availability-hours,
                            last-active: current-block
                          })
                        )
      (map-set counselor-availability
        { counselor: counselor }
        {
          is-online: is-online,
          max-concurrent-sessions: max-concurrent,
          current-active-sessions: u0,
          preferred-specialties: preferred-specialties,
          availability-hours: availability-hours,
          last-active: current-block,
          response-rate: u100
        }
      )
    )
    
    (if (and is-online (is-none existing-availability))
        (var-set active-counselors (+ (var-get active-counselors) u1))
        true
    )
    
    (ok true)
  )
)

;; Feedback and rating system
(define-public (submit-session-feedback (session-id uint) (overall-rating uint) (communication-rating uint)
                                        (helpfulness-rating uint) (professionalism-rating uint)
                                        (would-recommend bool) (detailed-feedback (string-ascii 300)))
  (let (
    (session (unwrap! (map-get? counseling-sessions { session-id: session-id }) ERR-NOT-FOUND))
    (reviewer tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (is-eq (get status session) "completed") ERR-INVALID-STATUS)
    (asserts! (or (is-eq reviewer (get client session)) (is-eq reviewer (get counselor session))) ERR-UNAUTHORIZED)
    (asserts! (and (>= overall-rating u1) (<= overall-rating u5)) ERR-INVALID-RATING)
    
    ;; Determine feedback type
    (let (
      (feedback-type (if (is-eq reviewer (get client session)) "client" "counselor"))
    )
      (map-set session-feedback
        { session-id: session-id, reviewer: reviewer }
        {
          overall-rating: overall-rating,
          communication-rating: communication-rating,
          helpfulness-rating: helpfulness-rating,
          professionalism-rating: professionalism-rating,
          would-recommend: would-recommend,
          detailed-feedback: detailed-feedback,
          feedback-type: feedback-type,
          submitted-at: current-block
        }
      )
    )
    (ok true)
  )
)

;; Dispute resolution system
(define-public (file-dispute (session-id uint) (dispute-type (string-ascii 30)) (description (string-ascii 300))
                             (evidence (string-ascii 200)))
  (let (
    (dispute-id (var-get next-dispute-id))
    (session (unwrap! (map-get? counseling-sessions { session-id: session-id }) ERR-NOT-FOUND))
    (complainant tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (or (is-eq complainant (get client session)) (is-eq complainant (get counselor session))) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status session) "completed") ERR-INVALID-STATUS)
    (asserts! (<= (- current-block (unwrap! (get ended-at session) ERR-INVALID-STATUS)) DISPUTE-WINDOW) ERR-SESSION-EXPIRED)
    
    ;; Determine respondent
    (let (
      (respondent (if (is-eq complainant (get client session)) (get counselor session) (get client session)))
    )
      (map-set session-disputes
        { dispute-id: dispute-id }
        {
          session-id: session-id,
          complainant: complainant,
          respondent: respondent,
          dispute-type: dispute-type,
          description: description,
          evidence: evidence,
          status: "open",
          filed-at: current-block,
          resolved-at: none,
          resolution: "",
          moderator: none
        }
      )
    )
    
    (var-set next-dispute-id (+ dispute-id u1))
    (var-set total-disputes (+ (var-get total-disputes) u1))
    (ok dispute-id)
  )
)

(define-public (resolve-dispute (dispute-id uint) (resolution (string-ascii 200)) (moderator principal))
  (let (
    (dispute (unwrap! (map-get? session-disputes { dispute-id: dispute-id }) ERR-NOT-FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (is-eq (get status dispute) "open") ERR-INVALID-STATUS)
    
    (map-set session-disputes
      { dispute-id: dispute-id }
      (merge dispute {
        status: "resolved",
        resolution: resolution,
        resolved-at: (some current-block),
        moderator: (some moderator)
      })
    )
    
    (var-set resolved-disputes (+ (var-get resolved-disputes) u1))
    (ok true)
  )
)

;; Quality assurance system
(define-public (conduct-quality-review (counselor principal) (review-period-start uint) (review-period-end uint)
                                       (sessions-reviewed uint) (average-quality-score uint)
                                       (improvement-areas (string-ascii 200)) (commendations (string-ascii 200))
                                       (action-required bool))
  (let (
    (review-id (var-get next-review-id))
    (reviewer tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (is-eq reviewer CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (< review-period-start review-period-end) ERR-INVALID-STATUS)
    (asserts! (> sessions-reviewed u0) ERR-INVALID-STATUS)
    
    (map-set quality-reviews
      { counselor: counselor, review-id: review-id }
      {
        reviewer: reviewer,
        review-period-start: review-period-start,
        review-period-end: review-period-end,
        sessions-reviewed: sessions-reviewed,
        average-quality-score: average-quality-score,
        improvement-areas: improvement-areas,
        commendations: commendations,
        action-required: action-required,
        completed-at: current-block
      }
    )
    
    (var-set next-review-id (+ review-id u1))
    (ok review-id)
  )
)

;; Peer support groups
(define-public (create-support-group (name (string-ascii 50)) (focus-area (string-ascii 50))
                                     (max-members uint) (meeting-schedule (string-ascii 100)))
  (let (
    (group-id (var-get next-group-id))
    (facilitator tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (> (len name) u0) ERR-INVALID-STATUS)
    (asserts! (> max-members u0) ERR-INVALID-STATUS)
    
    (map-set peer-support-groups
      { group-id: group-id }
      {
        name: name,
        focus-area: focus-area,
        facilitator: facilitator,
        member-count: u1, ;; Facilitator is first member
        max-members: max-members,
        is-active: true,
        meeting-schedule: meeting-schedule,
        created-at: current-block
      }
    )
    
    ;; Add facilitator as first member
    (map-set group-memberships
      { group-id: group-id, member: facilitator }
      {
        joined-at: current-block,
        participation-score: u100,
        contributions: u0,
        is-active: true
      }
    )
    
    (var-set next-group-id (+ group-id u1))
    (var-set total-support-groups (+ (var-get total-support-groups) u1))
    (ok group-id)
  )
)

(define-public (join-support-group (group-id uint))
  (let (
    (group (unwrap! (map-get? peer-support-groups { group-id: group-id }) ERR-NOT-FOUND))
    (member tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (get is-active group) ERR-INVALID-STATUS)
    (asserts! (< (get member-count group) (get max-members group)) ERR-COUNSELOR-UNAVAILABLE)
    (asserts! (is-none (map-get? group-memberships { group-id: group-id, member: member })) ERR-ALREADY-EXISTS)
    
    ;; Add member to group
    (map-set group-memberships
      { group-id: group-id, member: member }
      {
        joined-at: current-block,
        participation-score: u50,
        contributions: u0,
        is-active: true
      }
    )
    
    ;; Update group member count
    (map-set peer-support-groups
      { group-id: group-id }
      (merge group { member-count: (+ (get member-count group) u1) })
    )
    
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-session-info (session-id uint))
  (map-get? counseling-sessions { session-id: session-id })
)

(define-read-only (get-counselor-availability (counselor principal))
  (map-get? counselor-availability { counselor: counselor })
)

(define-read-only (get-session-feedback (session-id uint) (reviewer principal))
  (map-get? session-feedback { session-id: session-id, reviewer: reviewer })
)

(define-read-only (get-dispute-info (dispute-id uint))
  (map-get? session-disputes { dispute-id: dispute-id })
)

(define-read-only (get-quality-review (counselor principal) (review-id uint))
  (map-get? quality-reviews { counselor: counselor, review-id: review-id })
)

(define-read-only (get-support-group-info (group-id uint))
  (map-get? peer-support-groups { group-id: group-id })
)

(define-read-only (get-group-membership (group-id uint) (member principal))
  (map-get? group-memberships { group-id: group-id, member: member })
)

(define-read-only (get-counseling-stats)
  {
    total-sessions: (var-get next-session-id),
    total-disputes: (var-get total-disputes),
    resolved-disputes: (var-get resolved-disputes),
    active-counselors: (var-get active-counselors),
    total-support-groups: (var-get total-support-groups),
    next-review-id: (var-get next-review-id)
  }
)

