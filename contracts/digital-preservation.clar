
;; title: digital-preservation
;; version: 1.0.0
;; summary: Digital story preservation and format management system
;; description: Preserve stories in digital formats for future generations with redundancy and accessibility

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_NOT_FOUND (err u201))
(define-constant ERR_INVALID_INPUT (err u202))

;; data vars
(define-data-var archive-counter uint u0)
(define-data-var backup-counter uint u0)

;; data maps
(define-map digital-archives
    uint
    {
        archive-id: uint,
        story-id: uint,
        format-type: (string-ascii 20),
        file-hash: (string-ascii 64),
        file-size: uint,
        creation-date: uint,
        last-verified: uint,
        integrity-status: (string-ascii 20),
        backup-locations: (list 5 (string-ascii 100)),
        access-count: uint
    }
)

(define-map format-conversions
    uint
    {
        original-archive-id: uint,
        target-format: (string-ascii 20),
        converted-hash: (string-ascii 64),
        conversion-date: uint,
        quality-score: uint,
        converter: principal
    }
)

(define-map backup-schedules
    uint
    {
        archive-id: uint,
        backup-frequency: uint,
        next-backup: uint,
        backup-locations: (list 5 (string-ascii 100)),
        priority-level: uint
    }
)

;; public functions
(define-public (create-digital-archive
    (story-id uint)
    (format-type (string-ascii 20))
    (file-hash (string-ascii 64))
    (file-size uint)
    (backup-locations (list 5 (string-ascii 100)))
)
    (let (
        (archive-id (+ (var-get archive-counter) u1))
    )
        (map-set digital-archives archive-id {
            archive-id: archive-id,
            story-id: story-id,
            format-type: format-type,
            file-hash: file-hash,
            file-size: file-size,
            creation-date: block-height,
            last-verified: block-height,
            integrity-status: "verified",
            backup-locations: backup-locations,
            access-count: u0
        })
        
        (var-set archive-counter archive-id)
        (ok archive-id)
    )
)

(define-public (convert-format
    (archive-id uint)
    (target-format (string-ascii 20))
    (converted-hash (string-ascii 64))
    (quality-score uint)
)
    (let (
        (archive (unwrap! (map-get? digital-archives archive-id) ERR_NOT_FOUND))
    )
        (map-set format-conversions archive-id {
            original-archive-id: archive-id,
            target-format: target-format,
            converted-hash: converted-hash,
            conversion-date: block-height,
            quality-score: quality-score,
            converter: tx-sender
        })
        (ok true)
    )
)

(define-public (schedule-backup
    (archive-id uint)
    (backup-frequency uint)
    (backup-locations (list 5 (string-ascii 100)))
    (priority-level uint)
)
    (begin
        (map-set backup-schedules archive-id {
            archive-id: archive-id,
            backup-frequency: backup-frequency,
            next-backup: (+ block-height backup-frequency),
            backup-locations: backup-locations,
            priority-level: priority-level
        })
        (ok true)
    )
)

(define-public (verify-integrity
    (archive-id uint)
    (current-hash (string-ascii 64))
)
    (let (
        (archive (unwrap! (map-get? digital-archives archive-id) ERR_NOT_FOUND))
    )
        (let (
            (status (if (is-eq current-hash (get file-hash archive)) "verified" "corrupted"))
        )
            (map-set digital-archives archive-id (merge archive {
                last-verified: block-height,
                integrity-status: status
            }))
            (ok status)
        )
    )
)

;; read only functions
(define-read-only (get-digital-archive (archive-id uint))
    (map-get? digital-archives archive-id)
)

(define-read-only (get-format-conversion (archive-id uint))
    (map-get? format-conversions archive-id)
)

(define-read-only (get-backup-schedule (archive-id uint))
    (map-get? backup-schedules archive-id)
)

(define-read-only (get-total-archives)
    (var-get archive-counter)
)

