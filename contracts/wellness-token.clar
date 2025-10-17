;; wellness-token
;; Main contract for WellMind - manages wellness tokens, counselor registration, and session rewards
;; Provides the core token economy for peer-to-peer mental health support platform

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INSUFFICIENT-BALANCE (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-UNAUTHORIZED (err u105))
(define-constant ERR-NOT-COUNSELOR (err u106))
(define-constant ERR-INSUFFICIENT-STAKE (err u107))
(define-constant ERR-SESSION-NOT-FOUND (err u108))
(define-constant ERR-INVALID-RATING (err u109))
(define-constant ERR-SESSION-ALREADY-EXISTS (err u110))

;; Token and staking constants
(define-constant TOKEN-NAME "WellMind")
(define-constant TOKEN-SYMBOL "WELL")
(define-constant TOKEN-DECIMALS u6)
(define-constant MIN-COUNSELOR-STAKE u1000000) ;; 1 WELL token minimum stake
(define-constant BASE-SESSION-REWARD u100000) ;; 0.1 WELL per session
(define-constant RATING-BONUS-MULTIPLIER u25) ;; 25% bonus for high ratings
(define-constant REFERRAL-REWARD u50000) ;; 0.05 WELL for referrals
(define-constant INITIAL-USER-TOKENS u500000) ;; 0.5 WELL for new users

;; Token definition
(define-fungible-token wellness-token)

;; Data structures
(define-map counselors
  { counselor: principal }
  {
    name: (string-ascii 50),
    specialties: (string-ascii 200),
    credentials: (string-ascii 100),
    stake-amount: uint,
    reputation-score: uint,
    total-sessions: uint,
    completed-sessions: uint,
    average-rating: uint,
    is-active: bool,
    registered-at: uint
  }
)

(define-map user-profiles
  { user: principal }
  {
    total-tokens-earned: uint,
    sessions-completed: uint,
    referrals-made: uint,
    joined-at: uint,
    is-counselor: bool
  }
)

(define-map session-requests
  { session-id: uint }
  {
    client: principal,
    counselor: (optional principal),
    specialty-needed: (string-ascii 50),
    token-payment: uint,
    status: (string-ascii 20),
    created-at: uint,
    scheduled-at: (optional uint),
    completed-at: (optional uint)
  }
)

(define-map session-ratings
  { session-id: uint }
  {
    client-rating: uint,
    counselor-rating: uint,
    client-feedback: (string-ascii 200),
    counselor-feedback: (string-ascii 200),
    rated-at: uint
  }
)

(define-map referral-tracking
  { referrer: principal }
  { successful-referrals: uint, total-rewards: uint }
)

;; Variables
(define-data-var next-session-id uint u1)
(define-data-var total-counselors uint u0)
(define-data-var total-users uint u0)
(define-data-var total-sessions-created uint u0)
(define-data-var total-sessions-completed uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var platform-fee-rate uint u5) ;; 5% platform fee

;; Token management functions
(define-public (mint-tokens (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (try! (ft-mint? wellness-token amount recipient))
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) amount))
    (ok true)
  )
)

(define-public (transfer (amount uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR-UNAUTHORIZED)
    (try! (ft-transfer? wellness-token amount sender recipient))
    (ok true)
  )
)

;; User registration and onboarding
(define-public (register-user (referrer (optional principal)))
  (let (
    (user tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (is-none (map-get? user-profiles { user: user })) ERR-ALREADY-EXISTS)
    
    ;; Create user profile
    (map-set user-profiles
      { user: user }
      {
        total-tokens-earned: u0,
        sessions-completed: u0,
        referrals-made: u0,
        joined-at: current-block,
        is-counselor: false
      }
    )
    
    ;; Give initial tokens to new user
    (try! (ft-mint? wellness-token INITIAL-USER-TOKENS user))
    
    ;; Process referral if provided
    (match referrer
      some-referrer (begin
                      (try! (ft-mint? wellness-token REFERRAL-REWARD some-referrer))
                      (let (
                        (referrer-data (default-to { successful-referrals: u0, total-rewards: u0 } 
                                                  (map-get? referral-tracking { referrer: some-referrer })))
                      )
                        (map-set referral-tracking
                          { referrer: some-referrer }
                          {
                            successful-referrals: (+ (get successful-referrals referrer-data) u1),
                            total-rewards: (+ (get total-rewards referrer-data) REFERRAL-REWARD)
                          }
                        )
                      )
                    )
      true
    )
    
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

;; Counselor registration and management
(define-public (register-counselor (name (string-ascii 50)) (specialties (string-ascii 200)) 
                                  (credentials (string-ascii 100)) (stake-amount uint))
  (let (
    (counselor tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (>= stake-amount MIN-COUNSELOR-STAKE) ERR-INSUFFICIENT-STAKE)
    (asserts! (>= (ft-get-balance wellness-token counselor) stake-amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (is-none (map-get? counselors { counselor: counselor })) ERR-ALREADY-EXISTS)
    
    ;; Ensure user is registered first
    (match (map-get? user-profiles { user: counselor })
      some-profile (begin
                     ;; Transfer stake to contract
                     (try! (ft-transfer? wellness-token stake-amount counselor (as-contract tx-sender)))
                     
                     ;; Register as counselor
                     (map-set counselors
                       { counselor: counselor }
                       {
                         name: name,
                         specialties: specialties,
                         credentials: credentials,
                         stake-amount: stake-amount,
                         reputation-score: u100, ;; Start with neutral reputation
                         total-sessions: u0,
                         completed-sessions: u0,
                         average-rating: u0,
                         is-active: true,
                         registered-at: current-block
                       }
                     )
                     
                     ;; Update user profile
                     (map-set user-profiles
                       { user: counselor }
                       (merge some-profile { is-counselor: true })
                     )
                     
                     (var-set total-counselors (+ (var-get total-counselors) u1))
                     (ok true)
                   )
      ERR-NOT-FOUND
    )
  )
)

(define-public (update-counselor-status (counselor principal) (is-active bool))
  (let (
    (counselor-info (unwrap! (map-get? counselors { counselor: counselor }) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender counselor)) ERR-UNAUTHORIZED)
    
    (map-set counselors
      { counselor: counselor }
      (merge counselor-info { is-active: is-active })
    )
    (ok true)
  )
)

;; Session management
(define-public (request-session (specialty-needed (string-ascii 50)) (token-payment uint))
  (let (
    (session-id (var-get next-session-id))
    (client tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (>= (ft-get-balance wellness-token client) token-payment) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> token-payment u0) ERR-INVALID-AMOUNT)
    
    ;; Ensure client is registered
    (asserts! (is-some (map-get? user-profiles { user: client })) ERR-NOT-FOUND)
    
    ;; Create session request
    (map-set session-requests
      { session-id: session-id }
      {
        client: client,
        counselor: none,
        specialty-needed: specialty-needed,
        token-payment: token-payment,
        status: "pending",
        created-at: current-block,
        scheduled-at: none,
        completed-at: none
      }
    )
    
    ;; Lock payment tokens
    (try! (ft-transfer? wellness-token token-payment client (as-contract tx-sender)))
    
    (var-set next-session-id (+ session-id u1))
    (var-set total-sessions-created (+ (var-get total-sessions-created) u1))
    (ok session-id)
  )
)

(define-public (accept-session (session-id uint))
  (let (
    (session (unwrap! (map-get? session-requests { session-id: session-id }) ERR-SESSION-NOT-FOUND))
    (counselor tx-sender)
    (counselor-info (unwrap! (map-get? counselors { counselor: counselor }) ERR-NOT-COUNSELOR))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq (get status session) "pending") ERR-UNAUTHORIZED)
    (asserts! (get is-active counselor-info) ERR-UNAUTHORIZED)
    
    ;; Update session with counselor
    (map-set session-requests
      { session-id: session-id }
      (merge session {
        counselor: (some counselor),
        status: "accepted",
        scheduled-at: (some current-block)
      })
    )
    
    ;; Update counselor stats
    (map-set counselors
      { counselor: counselor }
      (merge counselor-info {
        total-sessions: (+ (get total-sessions counselor-info) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (complete-session (session-id uint))
  (let (
    (session (unwrap! (map-get? session-requests { session-id: session-id }) ERR-SESSION-NOT-FOUND))
    (counselor-principal (unwrap! (get counselor session) ERR-NOT-FOUND))
    (counselor-info (unwrap! (map-get? counselors { counselor: counselor-principal }) ERR-NOT-FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (or (is-eq tx-sender (get client session)) (is-eq tx-sender counselor-principal)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status session) "accepted") ERR-UNAUTHORIZED)
    
    ;; Mark session as completed
    (map-set session-requests
      { session-id: session-id }
      (merge session {
        status: "completed",
        completed-at: (some current-block)
      })
    )
    
    ;; Calculate and distribute rewards
    (let (
      (base-reward BASE-SESSION-REWARD)
      (platform-fee (/ (* (get token-payment session) (var-get platform-fee-rate)) u100))
      (counselor-payment (- (get token-payment session) platform-fee))
    )
      ;; Pay counselor from escrowed tokens
      (try! (as-contract (ft-transfer? wellness-token counselor-payment tx-sender counselor-principal)))
      
      ;; Mint bonus reward tokens for counselor
      (try! (ft-mint? wellness-token base-reward counselor-principal))
      
      ;; Update counselor completed sessions
      (map-set counselors
        { counselor: counselor-principal }
        (merge counselor-info {
          completed-sessions: (+ (get completed-sessions counselor-info) u1)
        })
      )
      
      ;; Update client session count
      (let (
        (client-profile (unwrap! (map-get? user-profiles { user: (get client session) }) ERR-NOT-FOUND))
      )
        (map-set user-profiles
          { user: (get client session) }
          (merge client-profile {
            sessions-completed: (+ (get sessions-completed client-profile) u1)
          })
        )
      )
      
      (var-set total-sessions-completed (+ (var-get total-sessions-completed) u1))
      (ok true)
    )
  )
)

;; Rating system
(define-public (rate-session (session-id uint) (rating uint) (feedback (string-ascii 200)) (is-counselor-rating bool))
  (let (
    (session (unwrap! (map-get? session-requests { session-id: session-id }) ERR-SESSION-NOT-FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq (get status session) "completed") ERR-UNAUTHORIZED)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
    
    ;; Verify rater is part of the session
    (asserts! (or 
                (and (not is-counselor-rating) (is-eq tx-sender (get client session)))
                (and is-counselor-rating (is-eq tx-sender (unwrap! (get counselor session) ERR-NOT-FOUND)))
              ) ERR-UNAUTHORIZED)
    
    ;; Get existing rating or create new one
    (let (
      (existing-rating (map-get? session-ratings { session-id: session-id }))
    )
      (match existing-rating
        some-rating (if is-counselor-rating
                       (map-set session-ratings
                         { session-id: session-id }
                         (merge some-rating {
                           counselor-rating: rating,
                           counselor-feedback: feedback,
                           rated-at: current-block
                         })
                       )
                       (map-set session-ratings
                         { session-id: session-id }
                         (merge some-rating {
                           client-rating: rating,
                           client-feedback: feedback,
                           rated-at: current-block
                         })
                       )
                     )
        (if is-counselor-rating
           (map-set session-ratings
             { session-id: session-id }
             {
               client-rating: u0,
               counselor-rating: rating,
               client-feedback: "",
               counselor-feedback: feedback,
               rated-at: current-block
             }
           )
           (map-set session-ratings
             { session-id: session-id }
             {
               client-rating: rating,
               counselor-rating: u0,
               client-feedback: feedback,
               counselor-feedback: "",
               rated-at: current-block
             }
           )
        )
      )
    )
    
    ;; Update counselor average rating if client rating
    (if (not is-counselor-rating)
        (let (
          (counselor-principal (unwrap! (get counselor session) ERR-NOT-FOUND))
          (counselor-info (unwrap! (map-get? counselors { counselor: counselor-principal }) ERR-NOT-FOUND))
        )
          (try! (update-counselor-rating counselor-principal rating (get completed-sessions counselor-info)))
          (ok true)
        )
        (ok true)
    )
  )
)

;; Helper functions
(define-private (update-counselor-rating (counselor principal) (new-rating uint) (total-completed uint))
  (let (
    (counselor-info (unwrap! (map-get? counselors { counselor: counselor }) ERR-NOT-FOUND))
    (current-avg (get average-rating counselor-info))
    (new-avg (if (is-eq total-completed u1)
               new-rating
               (/ (+ (* current-avg (- total-completed u1)) new-rating) total-completed)
             ))
  )
    (map-set counselors
      { counselor: counselor }
      (merge counselor-info { average-rating: new-avg })
    )
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-token-balance (user principal))
  (ft-get-balance wellness-token user)
)

(define-read-only (get-total-supply)
  (ft-get-supply wellness-token)
)

(define-read-only (get-counselor-info (counselor principal))
  (map-get? counselors { counselor: counselor })
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

(define-read-only (get-session-info (session-id uint))
  (map-get? session-requests { session-id: session-id })
)

(define-read-only (get-session-rating (session-id uint))
  (map-get? session-ratings { session-id: session-id })
)

(define-read-only (get-referral-stats (referrer principal))
  (map-get? referral-tracking { referrer: referrer })
)

(define-read-only (get-platform-stats)
  {
    total-counselors: (var-get total-counselors),
    total-users: (var-get total-users),
    total-sessions-created: (var-get total-sessions-created),
    total-sessions-completed: (var-get total-sessions-completed),
    total-tokens-distributed: (var-get total-tokens-distributed),
    platform-fee-rate: (var-get platform-fee-rate)
  }
)

