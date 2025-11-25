;; ArtistForge - Decentralized Creative Commission Marketplace
;; A platform connecting artists with clients for custom creative work

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-invalid-amount (err u106))

;; Data Variables
(define-data-var commission-counter uint u0)
(define-data-var marketplace-cut uint u7) ;; 7% marketplace cut

;; Commission Status
(define-constant status-posted u1)
(define-constant status-claimed u2)
(define-constant status-creating u3)
(define-constant status-delivered u4)
(define-constant status-voided u5)
(define-constant status-contested u6)

;; Data Maps
(define-map creative-commissions
  { commission-id: uint }
  {
    client: principal,
    artist: (optional principal),
    project-name: (string-ascii 100),
    brief: (string-ascii 500),
    art-type: (string-ascii 50),
    offer: uint,
    status: uint,
    listed-at: uint,
    delivered-at: (optional uint)
  }
)

(define-map artist-portfolios
  { artist: principal }
  {
    artist-name: (string-ascii 50),
    specialties: (string-ascii 200),
    reputation: uint,
    finished-works: uint,
    accepting-work: bool
  }
)

(define-map commission-pitches
  { commission-id: uint, artist: principal }
  {
    quote: uint,
    pitch-note: (string-ascii 300),
    pitched-at: uint
  }
)

(define-map held-funds
  { commission-id: uint }
  { amount: uint }
)

;; Read-Only Functions
(define-read-only (get-creative-commission (commission-id uint))
  (map-get? creative-commissions { commission-id: commission-id })
)

(define-read-only (get-artist-portfolio (artist principal))
  (map-get? artist-portfolios { artist: artist })
)

(define-read-only (get-pitch (commission-id uint) (artist principal))
  (map-get? commission-pitches { commission-id: commission-id, artist: artist })
)

(define-read-only (get-held-funds (commission-id uint))
  (default-to u0 (get amount (map-get? held-funds { commission-id: commission-id })))
)

(define-read-only (get-marketplace-cut)
  (var-get marketplace-cut)
)

(define-read-only (get-commission-counter)
  (var-get commission-counter)
)

;; Public Functions

;; Post a creative commission
(define-public (post-commission 
  (project-name (string-ascii 100))
  (brief (string-ascii 500))
  (art-type (string-ascii 50))
  (offer uint))
  (let
    (
      (commission-id (+ (var-get commission-counter) u1))
      (current-height stacks-block-height)
    )
    (asserts! (> offer u0) err-invalid-amount)
    
    ;; Hold funds in contract
    (try! (stx-transfer? offer tx-sender (as-contract tx-sender)))
    
    ;; Create the commission
    (map-set creative-commissions
      { commission-id: commission-id }
      {
        client: tx-sender,
        artist: none,
        project-name: project-name,
        brief: brief,
        art-type: art-type,
        offer: offer,
        status: status-posted,
        listed-at: current-height,
        delivered-at: none
      }
    )
    
    ;; Store held funds
    (map-set held-funds
      { commission-id: commission-id }
      { amount: offer }
    )
    
    ;; Increment counter
    (var-set commission-counter commission-id)
    
    (ok commission-id)
  )
)

;; Register as an artist
(define-public (register-artist
  (artist-name (string-ascii 50))
  (specialties (string-ascii 200)))
  (begin
    (asserts! (is-none (map-get? artist-portfolios { artist: tx-sender })) err-already-exists)
    
    (map-set artist-portfolios
      { artist: tx-sender }
      {
        artist-name: artist-name,
        specialties: specialties,
        reputation: u0,
        finished-works: u0,
        accepting-work: true
      }
    )
    (ok true)
  )
)

;; Submit a pitch for commission
(define-public (submit-pitch
  (commission-id uint)
  (quote uint)
  (pitch-note (string-ascii 300)))
  (let
    (
      (commission (unwrap! (map-get? creative-commissions { commission-id: commission-id }) err-not-found))
      (artist-portfolio (unwrap! (map-get? artist-portfolios { artist: tx-sender }) err-unauthorized))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (get status commission) status-posted) err-invalid-status)
    (asserts! (get accepting-work artist-portfolio) err-unauthorized)
    (asserts! (> quote u0) err-invalid-amount)
    
    (map-set commission-pitches
      { commission-id: commission-id, artist: tx-sender }
      {
        quote: quote,
        pitch-note: pitch-note,
        pitched-at: current-height
      }
    )
    (ok true)
  )
)

;; Award commission to artist
(define-public (award-commission (commission-id uint) (artist principal))
  (let
    (
      (commission (unwrap! (map-get? creative-commissions { commission-id: commission-id }) err-not-found))
      (pitch (unwrap! (map-get? commission-pitches { commission-id: commission-id, artist: artist }) err-not-found))
    )
    (asserts! (is-eq (get client commission) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status commission) status-posted) err-invalid-status)
    
    (map-set creative-commissions
      { commission-id: commission-id }
      (merge commission {
        artist: (some artist),
        status: status-claimed
      })
    )
    (ok true)
  )
)

;; Begin creating artwork
(define-public (begin-creation (commission-id uint))
  (let
    (
      (commission (unwrap! (map-get? creative-commissions { commission-id: commission-id }) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get artist commission)) err-unauthorized)
    (asserts! (is-eq (get status commission) status-claimed) err-invalid-status)
    
    (map-set creative-commissions
      { commission-id: commission-id }
      (merge commission { status: status-creating })
    )
    (ok true)
  )
)

;; Deliver completed artwork
(define-public (deliver-artwork (commission-id uint))
  (let
    (
      (commission (unwrap! (map-get? creative-commissions { commission-id: commission-id }) err-not-found))
      (current-height stacks-block-height)
    )
    (asserts! (is-eq (some tx-sender) (get artist commission)) err-unauthorized)
    (asserts! (is-eq (get status commission) status-creating) err-invalid-status)
    
    (map-set creative-commissions
      { commission-id: commission-id }
      (merge commission {
        status: status-delivered,
        delivered-at: (some current-height)
      })
    )
    (ok true)
  )
)

;; Release payment to artist
(define-public (release-funds (commission-id uint))
  (let
    (
      (commission (unwrap! (map-get? creative-commissions { commission-id: commission-id }) err-not-found))
      (held (get-held-funds commission-id))
      (artist (unwrap! (get artist commission) err-not-found))
      (platform-share (/ (* held (var-get marketplace-cut)) u100))
      (artist-share (- held platform-share))
      (artist-portfolio (unwrap! (map-get? artist-portfolios { artist: artist }) err-not-found))
    )
    (asserts! (is-eq (get client commission) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status commission) status-delivered) err-invalid-status)
    (asserts! (> held u0) err-insufficient-funds)
    
    ;; Pay artist
    (try! (as-contract (stx-transfer? artist-share tx-sender artist)))
    
    ;; Pay platform
    (try! (as-contract (stx-transfer? platform-share tx-sender contract-owner)))
    
    ;; Update artist stats
    (map-set artist-portfolios
      { artist: artist }
      (merge artist-portfolio {
        finished-works: (+ (get finished-works artist-portfolio) u1)
      })
    )
    
    ;; Clear held funds
    (map-delete held-funds { commission-id: commission-id })
    
    (ok true)
  )
)

;; Void a commission (only if not claimed)
(define-public (void-commission (commission-id uint))
  (let
    (
      (commission (unwrap! (map-get? creative-commissions { commission-id: commission-id }) err-not-found))
      (held (get-held-funds commission-id))
    )
    (asserts! (is-eq (get client commission) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status commission) status-posted) err-invalid-status)
    
    ;; Refund client
    (try! (as-contract (stx-transfer? held tx-sender (get client commission))))
    
    ;; Update commission status
    (map-set creative-commissions
      { commission-id: commission-id }
      (merge commission { status: status-voided })
    )
    
    ;; Clear held funds
    (map-delete held-funds { commission-id: commission-id })
    
    (ok true)
  )
)

;; Review artist after completion
(define-public (review-artist (artist principal) (reputation uint))
  (let
    (
      (artist-portfolio (unwrap! (map-get? artist-portfolios { artist: artist }) err-not-found))
      (current-reputation (get reputation artist-portfolio))
      (finished-works (get finished-works artist-portfolio))
      (new-reputation (if (is-eq current-reputation u0)
                     reputation
                     (/ (+ (* current-reputation finished-works) reputation) (+ finished-works u1))))
    )
    (asserts! (<= reputation u5) err-invalid-amount)
    (asserts! (> reputation u0) err-invalid-amount)
    
    (map-set artist-portfolios
      { artist: artist }
      (merge artist-portfolio { reputation: new-reputation })
    )
    (ok true)
  )
)

;; Admin function to update marketplace cut
(define-public (set-marketplace-cut (new-cut uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-cut u20) err-invalid-amount) ;; Max 20% cut
    (var-set marketplace-cut new-cut)
    (ok true)
  )
)