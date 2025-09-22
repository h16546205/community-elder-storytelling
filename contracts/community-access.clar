
;; title: community-access
;; version: 1.0.0
;; summary: Community access control and story sharing system
;; description: Provide community access to preserved stories and wisdom with permission management

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_NOT_FOUND (err u301))
(define-constant ERR_INVALID_INPUT (err u302))
(define-constant ERR_ACCESS_DENIED (err u303))

;; data vars
(define-data-var access-request-counter uint u0)
(define-data-var community-member-counter uint u0)

;; data maps
(define-map community-members
    principal
    {
        member-id: uint,
        name: (string-utf8 100),
        role: (string-ascii 30),
        access-level: uint,
        registration-date: uint,
        last-access: uint,
        stories-accessed: uint,
        trusted: bool
    }
)

(define-map story-permissions
    uint
    {
        story-id: uint,
        owner: principal,
        public-access: bool,
        restricted-users: (list 20 principal),
        allowed-roles: (list 5 (string-ascii 30)),
        access-conditions: (string-utf8 300),
        view-count: uint,
        last-accessed: uint
    }
)

(define-map access-logs
    { story-id: uint, accessor: principal }
    {
        access-timestamp: uint,
        access-type: (string-ascii 20),
        duration: (optional uint),
        device-info: (optional (string-ascii 100))
    }
)

(define-map access-requests
    uint
    {
        request-id: uint,
        requester: principal,
        story-id: uint,
        requested-access-level: uint,
        reason: (string-utf8 500),
        request-date: uint,
        status: (string-ascii 20),
        reviewer: (optional principal),
        review-date: (optional uint)
    }
)

(define-map featured-community-stories
    uint
    {
        story-id: uint,
        featured-date: uint,
        feature-reason: (string-utf8 300),
        curator: principal,
        display-priority: uint,
        active: bool
    }
)

(define-map community-events
    uint
    {
        event-id: uint,
        organizer: principal,
        event-name: (string-utf8 200),
        event-description: (string-utf8 1000),
        featured-stories: (list 20 uint),
        event-date: uint,
        location: (string-utf8 200),
        participants: (list 50 principal),
        event-type: (string-ascii 30)
    }
)

;; public functions
(define-public (register-community-member
    (name (string-utf8 100))
    (role (string-ascii 30))
)
    (let (
        (member-id (+ (var-get community-member-counter) u1))
    )
        (map-set community-members tx-sender {
            member-id: member-id,
            name: name,
            role: role,
            access-level: u1,
            registration-date: block-height,
            last-access: block-height,
            stories-accessed: u0,
            trusted: false
        })
        
        (var-set community-member-counter member-id)
        (ok member-id)
    )
)

(define-public (set-story-permissions
    (story-id uint)
    (public-access bool)
    (restricted-users (list 20 principal))
    (allowed-roles (list 5 (string-ascii 30)))
    (access-conditions (string-utf8 300))
)
    (begin
        (map-set story-permissions story-id {
            story-id: story-id,
            owner: tx-sender,
            public-access: public-access,
            restricted-users: restricted-users,
            allowed-roles: allowed-roles,
            access-conditions: access-conditions,
            view-count: u0,
            last-accessed: u0
        })
        (ok true)
    )
)

(define-public (request-story-access
    (story-id uint)
    (requested-access-level uint)
    (reason (string-utf8 500))
)
    (let (
        (request-id (+ (var-get access-request-counter) u1))
    )
        (map-set access-requests request-id {
            request-id: request-id,
            requester: tx-sender,
            story-id: story-id,
            requested-access-level: requested-access-level,
            reason: reason,
            request-date: block-height,
            status: "pending",
            reviewer: none,
            review-date: none
        })
        
        (var-set access-request-counter request-id)
        (ok request-id)
    )
)

(define-public (access-story
    (story-id uint)
    (access-type (string-ascii 20))
)
    (let (
        (permissions (unwrap! (map-get? story-permissions story-id) ERR_NOT_FOUND))
        (member (unwrap! (map-get? community-members tx-sender) ERR_NOT_FOUND))
    )
        (asserts! (can-access-story story-id tx-sender) ERR_ACCESS_DENIED)
        
        ;; Log the access
        (map-set access-logs { story-id: story-id, accessor: tx-sender } {
            access-timestamp: block-height,
            access-type: access-type,
            duration: none,
            device-info: none
        })
        
        ;; Update permissions view count
        (map-set story-permissions story-id (merge permissions {
            view-count: (+ (get view-count permissions) u1),
            last-accessed: block-height
        }))
        
        ;; Update member stats
        (map-set community-members tx-sender (merge member {
            last-access: block-height,
            stories-accessed: (+ (get stories-accessed member) u1)
        }))
        
        (ok true)
    )
)

(define-public (feature-story
    (story-id uint)
    (feature-reason (string-utf8 300))
    (display-priority uint)
)
    (begin
        (asserts! (or (is-eq tx-sender CONTRACT_OWNER)
                      (is-some (map-get? community-members tx-sender))) ERR_UNAUTHORIZED)
        
        (map-set featured-community-stories story-id {
            story-id: story-id,
            featured-date: block-height,
            feature-reason: feature-reason,
            curator: tx-sender,
            display-priority: display-priority,
            active: true
        })
        
        (ok true)
    )
)

(define-public (organize-community-event
    (event-name (string-utf8 200))
    (event-description (string-utf8 1000))
    (featured-stories (list 20 uint))
    (event-date uint)
    (location (string-utf8 200))
    (event-type (string-ascii 30))
)
    (let (
        (event-id (+ (var-get access-request-counter) u2000000))
    )
        (map-set community-events event-id {
            event-id: event-id,
            organizer: tx-sender,
            event-name: event-name,
            event-description: event-description,
            featured-stories: featured-stories,
            event-date: event-date,
            location: location,
            participants: (list),
            event-type: event-type
        })
        
        (ok event-id)
    )
)

(define-public (approve-access-request
    (request-id uint)
    (approved bool)
)
    (let (
        (request (unwrap! (map-get? access-requests request-id) ERR_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        
        (map-set access-requests request-id (merge request {
            status: (if approved "approved" "denied"),
            reviewer: (some tx-sender),
            review-date: (some block-height)
        }))
        
        (ok approved)
    )
)

;; read only functions
(define-read-only (get-community-member (member-address principal))
    (map-get? community-members member-address)
)

(define-read-only (get-story-permissions (story-id uint))
    (map-get? story-permissions story-id)
)

(define-read-only (get-access-log (story-id uint) (accessor principal))
    (map-get? access-logs { story-id: story-id, accessor: accessor })
)

(define-read-only (get-access-request (request-id uint))
    (map-get? access-requests request-id)
)

(define-read-only (get-featured-story (story-id uint))
    (map-get? featured-community-stories story-id)
)

(define-read-only (get-community-event (event-id uint))
    (map-get? community-events event-id)
)

(define-read-only (can-access-story (story-id uint) (accessor principal))
    (let (
        (permissions (map-get? story-permissions story-id))
        (member (map-get? community-members accessor))
    )
        (match permissions
            perms
                (or (get public-access perms)
                    (is-eq accessor (get owner perms))
                    (is-some (index-of (get restricted-users perms) accessor)))
            false
        )
    )
)

(define-read-only (get-total-members)
    (var-get community-member-counter)
)

(define-read-only (get-total-access-requests)
    (var-get access-request-counter)
)

