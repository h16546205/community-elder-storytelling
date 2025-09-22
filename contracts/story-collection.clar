
;; title: story-collection
;; version: 1.0.0
;; summary: Elder story collection and cataloging system
;; description: This contract manages the collection and cataloging of stories from community elders,
;;              providing structured documentation and verification of community wisdom and history.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_INPUT (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INSUFFICIENT_PERMISSIONS (err u104))
(define-constant MIN_STORY_LENGTH u50)
(define-constant MAX_STORY_LENGTH u5000)
(define-constant MAX_TAGS u10)

;; data vars
(define-data-var story-counter uint u0)
(define-data-var storyteller-counter uint u0)
(define-data-var collection-counter uint u0)
(define-data-var system-active bool true)

;; data maps
(define-map storytellers
    principal
    {
        storyteller-id: uint,
        name: (string-utf8 100),
        age: uint,
        bio: (string-utf8 500),
        location: (string-utf8 100),
        cultural-background: (string-utf8 200),
        languages: (list 5 (string-ascii 20)),
        specialties: (list 10 (string-ascii 50)),
        verified: bool,
        story-count: uint,
        registration-date: uint,
        last-active: uint,
        reputation-score: uint
    }
)

(define-map stories
    uint
    {
        story-id: uint,
        storyteller: principal,
        title: (string-utf8 200),
        content: (string-utf8 5000),
        category: (string-ascii 50),
        themes: (list 10 (string-ascii 30)),
        cultural-context: (string-utf8 300),
        historical-period: (optional (string-utf8 100)),
        language: (string-ascii 20),
        recording-date: uint,
        collection-method: (string-ascii 30),
        location-recorded: (string-utf8 100),
        collaborators: (list 5 principal),
        status: (string-ascii 20),
        verification-status: (string-ascii 20),
        access-level: (string-ascii 20),
        tags: (list 10 (string-ascii 30))
    }
)

(define-map story-collections
    uint
    {
        collection-id: uint,
        curator: principal,
        title: (string-utf8 200),
        description: (string-utf8 1000),
        theme: (string-ascii 50),
        story-ids: (list 50 uint),
        creation-date: uint,
        last-updated: uint,
        public: bool,
        featured: bool,
        community-votes: uint
    }
)

(define-map story-metadata
    uint
    {
        audio-hash: (optional (string-ascii 64)),
        video-hash: (optional (string-ascii 64)),
        image-hashes: (list 10 (string-ascii 64)),
        transcript-hash: (optional (string-ascii 64)),
        duration: (optional uint),
        file-size: (optional uint),
        format: (optional (string-ascii 20)),
        quality-rating: uint
    }
)

(define-map story-relationships
    uint
    {
        related-stories: (list 20 uint),
        sequel-to: (optional uint),
        part-of-series: (optional uint),
        inspired-by: (list 5 uint),
        references: (list 10 (string-utf8 100))
    }
)

(define-map collection-sessions
    uint
    {
        session-id: uint,
        collector: principal,
        storyteller: principal,
        session-date: uint,
        location: (string-utf8 100),
        duration: uint,
        stories-collected: (list 10 uint),
        session-notes: (string-utf8 500),
        equipment-used: (string-utf8 200),
        witnesses: (list 5 principal)
    }
)

(define-map story-ratings
    { story-id: uint, rater: principal }
    {
        rating: uint,
        review: (optional (string-utf8 300)),
        aspects: {
            authenticity: uint,
            cultural-value: uint,
            storytelling-quality: uint,
            historical-significance: uint
        },
        timestamp: uint
    }
)

(define-map community-nominations
    principal
    {
        nominator: principal,
        nominee: principal,
        nomination-reason: (string-utf8 500),
        nomination-date: uint,
        status: (string-ascii 20),
        community-support: uint
    }
)

;; public functions
(define-public (register-storyteller
    (name (string-utf8 100))
    (age uint)
    (bio (string-utf8 500))
    (location (string-utf8 100))
    (cultural-background (string-utf8 200))
    (languages (list 5 (string-ascii 20)))
    (specialties (list 10 (string-ascii 50)))
)
    (let (
        (storyteller-id (+ (var-get storyteller-counter) u1))
    )
        (asserts! (var-get system-active) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? storytellers tx-sender)) ERR_ALREADY_EXISTS)
        (asserts! (>= (len name) u2) ERR_INVALID_INPUT)
        (asserts! (and (>= age u50) (<= age u120)) ERR_INVALID_INPUT)
        (asserts! (>= (len bio) u20) ERR_INVALID_INPUT)
        
        (map-set storytellers tx-sender {
            storyteller-id: storyteller-id,
            name: name,
            age: age,
            bio: bio,
            location: location,
            cultural-background: cultural-background,
            languages: languages,
            specialties: specialties,
            verified: false,
            story-count: u0,
            registration-date: block-height,
            last-active: block-height,
            reputation-score: u50
        })
        
        (var-set storyteller-counter storyteller-id)
        
        (ok storyteller-id)
    )
)

(define-public (submit-story
    (title (string-utf8 200))
    (content (string-utf8 5000))
    (category (string-ascii 50))
    (themes (list 10 (string-ascii 30)))
    (cultural-context (string-utf8 300))
    (historical-period (optional (string-utf8 100)))
    (language (string-ascii 20))
    (collection-method (string-ascii 30))
    (location-recorded (string-utf8 100))
    (collaborators (list 5 principal))
    (access-level (string-ascii 20))
    (tags (list 10 (string-ascii 30)))
)
    (let (
        (story-id (+ (var-get story-counter) u1))
        (storyteller (unwrap! (map-get? storytellers tx-sender) ERR_NOT_FOUND))
    )
        (asserts! (var-get system-active) ERR_UNAUTHORIZED)
        (asserts! (>= (len title) u5) ERR_INVALID_INPUT)
        (asserts! (and (>= (len content) MIN_STORY_LENGTH) (<= (len content) MAX_STORY_LENGTH)) ERR_INVALID_INPUT)
        (asserts! (>= (len themes) u1) ERR_INVALID_INPUT)
        (asserts! (<= (len tags) MAX_TAGS) ERR_INVALID_INPUT)
        
        (map-set stories story-id {
            story-id: story-id,
            storyteller: tx-sender,
            title: title,
            content: content,
            category: category,
            themes: themes,
            cultural-context: cultural-context,
            historical-period: historical-period,
            language: language,
            recording-date: block-height,
            collection-method: collection-method,
            location-recorded: location-recorded,
            collaborators: collaborators,
            status: "draft",
            verification-status: "pending",
            access-level: access-level,
            tags: tags
        })
        
        ;; Update storyteller stats
        (map-set storytellers tx-sender (merge storyteller {
            story-count: (+ (get story-count storyteller) u1),
            last-active: block-height
        }))
        
        (var-set story-counter story-id)
        
        (ok story-id)
    )
)

(define-public (add-story-metadata
    (story-id uint)
    (audio-hash (optional (string-ascii 64)))
    (video-hash (optional (string-ascii 64)))
    (image-hashes (list 10 (string-ascii 64)))
    (transcript-hash (optional (string-ascii 64)))
    (duration (optional uint))
    (file-size (optional uint))
    (format (optional (string-ascii 20)))
)
    (let (
        (story (unwrap! (map-get? stories story-id) ERR_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get storyteller story)) ERR_UNAUTHORIZED)
        
        (map-set story-metadata story-id {
            audio-hash: audio-hash,
            video-hash: video-hash,
            image-hashes: image-hashes,
            transcript-hash: transcript-hash,
            duration: duration,
            file-size: file-size,
            format: format,
            quality-rating: u0
        })
        
        (ok true)
    )
)

(define-public (create-story-collection
    (title (string-utf8 200))
    (description (string-utf8 1000))
    (theme (string-ascii 50))
    (story-ids (list 50 uint))
    (public bool)
)
    (let (
        (collection-id (+ (var-get collection-counter) u1))
    )
        (asserts! (var-get system-active) ERR_UNAUTHORIZED)
        (asserts! (>= (len title) u5) ERR_INVALID_INPUT)
        (asserts! (>= (len description) u20) ERR_INVALID_INPUT)
        (asserts! (> (len story-ids) u0) ERR_INVALID_INPUT)
        
        ;; Verify all story IDs exist and are accessible
        (asserts! (fold verify-story-access story-ids true) ERR_UNAUTHORIZED)
        
        (map-set story-collections collection-id {
            collection-id: collection-id,
            curator: tx-sender,
            title: title,
            description: description,
            theme: theme,
            story-ids: story-ids,
            creation-date: block-height,
            last-updated: block-height,
            public: public,
            featured: false,
            community-votes: u0
        })
        
        (var-set collection-counter collection-id)
        
        (ok collection-id)
    )
)

(define-public (rate-story
    (story-id uint)
    (rating uint)
    (review (optional (string-utf8 300)))
    (authenticity uint)
    (cultural-value uint)
    (storytelling-quality uint)
    (historical-significance uint)
)
    (let (
        (story (unwrap! (map-get? stories story-id) ERR_NOT_FOUND))
    )
        (asserts! (var-get system-active) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq tx-sender (get storyteller story))) ERR_UNAUTHORIZED)
        (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_INPUT)
        (asserts! (and (>= authenticity u1) (<= authenticity u5)) ERR_INVALID_INPUT)
        (asserts! (and (>= cultural-value u1) (<= cultural-value u5)) ERR_INVALID_INPUT)
        (asserts! (and (>= storytelling-quality u1) (<= storytelling-quality u5)) ERR_INVALID_INPUT)
        (asserts! (and (>= historical-significance u1) (<= historical-significance u5)) ERR_INVALID_INPUT)
        
        (map-set story-ratings { story-id: story-id, rater: tx-sender } {
            rating: rating,
            review: review,
            aspects: {
                authenticity: authenticity,
                cultural-value: cultural-value,
                storytelling-quality: storytelling-quality,
                historical-significance: historical-significance
            },
            timestamp: block-height
        })
        
        (ok true)
    )
)

(define-public (verify-storyteller
    (storyteller-address principal)
)
    (let (
        (storyteller (unwrap! (map-get? storytellers storyteller-address) ERR_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        
        (map-set storytellers storyteller-address (merge storyteller {
            verified: true,
            reputation-score: (+ (get reputation-score storyteller) u20)
        }))
        
        (ok true)
    )
)

(define-public (publish-story
    (story-id uint)
)
    (let (
        (story (unwrap! (map-get? stories story-id) ERR_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get storyteller story)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status story) "draft") ERR_INVALID_INPUT)
        
        (map-set stories story-id (merge story {
            status: "published"
        }))
        
        (ok true)
    )
)

(define-public (nominate-storyteller
    (nominee principal)
    (nomination-reason (string-utf8 500))
)
    (begin
        (asserts! (var-get system-active) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq tx-sender nominee)) ERR_INVALID_INPUT)
        (asserts! (>= (len nomination-reason) u50) ERR_INVALID_INPUT)
        
        (map-set community-nominations nominee {
            nominator: tx-sender,
            nominee: nominee,
            nomination-reason: nomination-reason,
            nomination-date: block-height,
            status: "pending",
            community-support: u1
        })
        
        (ok true)
    )
)

(define-public (record-collection-session
    (storyteller principal)
    (session-date uint)
    (location (string-utf8 100))
    (duration uint)
    (stories-collected (list 10 uint))
    (session-notes (string-utf8 500))
    (equipment-used (string-utf8 200))
    (witnesses (list 5 principal))
)
    (let (
        (session-id (+ (var-get story-counter) u1000000)) ;; Offset to avoid conflicts
    )
        (asserts! (var-get system-active) ERR_UNAUTHORIZED)
        (asserts! (> duration u0) ERR_INVALID_INPUT)
        (asserts! (> (len stories-collected) u0) ERR_INVALID_INPUT)
        
        (map-set collection-sessions session-id {
            session-id: session-id,
            collector: tx-sender,
            storyteller: storyteller,
            session-date: session-date,
            location: location,
            duration: duration,
            stories-collected: stories-collected,
            session-notes: session-notes,
            equipment-used: equipment-used,
            witnesses: witnesses
        })
        
        (ok session-id)
    )
)

;; read only functions
(define-read-only (get-storyteller (storyteller-address principal))
    (map-get? storytellers storyteller-address)
)

(define-read-only (get-story (story-id uint))
    (map-get? stories story-id)
)

(define-read-only (get-story-collection (collection-id uint))
    (map-get? story-collections collection-id)
)

(define-read-only (get-story-metadata (story-id uint))
    (map-get? story-metadata story-id)
)

(define-read-only (get-story-rating (story-id uint) (rater principal))
    (map-get? story-ratings { story-id: story-id, rater: rater })
)

(define-read-only (get-collection-session (session-id uint))
    (map-get? collection-sessions session-id)
)

(define-read-only (get-total-stories)
    (var-get story-counter)
)

(define-read-only (get-total-storytellers)
    (var-get storyteller-counter)
)

(define-read-only (get-total-collections)
    (var-get collection-counter)
)

(define-read-only (get-system-status)
    (var-get system-active)
)

(define-read-only (get-storyteller-stats (storyteller-address principal))
    (let (
        (storyteller (map-get? storytellers storyteller-address))
    )
        (match storyteller
            st-data {
                verified: (get verified st-data),
                story-count: (get story-count st-data),
                reputation-score: (get reputation-score st-data),
                specialties: (get specialties st-data)
            }
            { verified: false, story-count: u0, reputation-score: u0, specialties: (list) }
        )
    )
)

;; private functions
(define-private (verify-story-access (story-id uint) (acc bool))
    (let (
        (story (map-get? stories story-id))
    )
        (match story
            story-data
                (and acc 
                     (not (is-eq (get access-level story-data) "private"))
                     (is-eq (get status story-data) "published"))
            false
        )
    )
)

(define-private (calculate-story-score (story-id uint))
    ;; Simplified scoring - would implement comprehensive rating aggregation
    u75
)

