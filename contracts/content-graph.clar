;; content-graph.clar
;; Skills graph management with prerequisites mapping, content versioning, and tagging

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-prerequisite-exists (err u104))

;; Data Variables
(define-data-var skill-count uint u0)
(define-data-var version-count uint u0)
(define-data-var prerequisite-count uint u0)

;; Data Maps

;; Skills
(define-map skills
  { skill-id: uint }
  {
    name: (string-ascii 100),
    difficulty: uint,
    description: (string-ascii 500),
    tags: (list 10 (string-ascii 50)),
    created-at: uint,
    updated-at: uint,
    created-by: principal,
    active: bool
  }
)

;; Prerequisites (directed graph edges)
(define-map prerequisites
  { skill-id: uint, prerequisite-id: uint }
  {
    required: bool,
    added-at: uint
  }
)

;; Content versions
(define-map content-versions
  { skill-id: uint, version: uint }
  {
    content-hash: (string-ascii 64),
    description: (string-ascii 200),
    created-at: uint,
    created-by: principal
  }
)

;; Skill version tracking
(define-map skill-versions
  { skill-id: uint }
  {
    current-version: uint,
    total-versions: uint
  }
)

;; Tag index for discovery
(define-map tag-skills
  { tag: (string-ascii 50), skill-id: uint }
  { indexed: bool }
)

;; Read-only functions

(define-read-only (get-skill (skill-id uint))
  (ok (map-get? skills { skill-id: skill-id }))
)

(define-read-only (get-prerequisite (skill-id uint) (prerequisite-id uint))
  (ok (map-get? prerequisites { skill-id: skill-id, prerequisite-id: prerequisite-id }))
)

(define-read-only (get-content-version (skill-id uint) (version uint))
  (ok (map-get? content-versions { skill-id: skill-id, version: version }))
)

(define-read-only (get-skill-version-info (skill-id uint))
  (ok (map-get? skill-versions { skill-id: skill-id }))
)

(define-read-only (get-skill-count)
  (ok (var-get skill-count))
)

(define-read-only (is-tag-indexed (tag (string-ascii 50)) (skill-id uint))
  (ok (is-some (map-get? tag-skills { tag: tag, skill-id: skill-id })))
)

;; Public functions

;; Create a new skill
(define-public (create-skill
  (name (string-ascii 100))
  (difficulty uint)
  (description (string-ascii 500))
  (tags (list 10 (string-ascii 50)))
  (timestamp uint))
  (let
    (
      (new-skill-id (+ (var-get skill-count) u1))
    )
    (asserts! (and (>= difficulty u1) (<= difficulty u10)) err-invalid-input)
    (asserts! (> (len name) u0) err-invalid-input)
    
    ;; Create skill
    (map-set skills
      { skill-id: new-skill-id }
      {
        name: name,
        difficulty: difficulty,
        description: description,
        tags: tags,
        created-at: timestamp,
        updated-at: timestamp,
        created-by: tx-sender,
        active: true
      }
    )
    
    ;; Initialize version tracking
    (map-set skill-versions
      { skill-id: new-skill-id }
      {
        current-version: u1,
        total-versions: u1
      }
    )
    
    ;; Index tags
    (fold index-tag-fold tags new-skill-id)
    
    (var-set skill-count new-skill-id)
    (ok new-skill-id)
  )
)

;; Helper function to index a single tag
(define-private (index-tag-fold (tag (string-ascii 50)) (skill-id uint))
  (begin
    (map-set tag-skills
      { tag: tag, skill-id: skill-id }
      { indexed: true }
    )
    skill-id
  )
)

;; Add a prerequisite relationship
(define-public (add-prerequisite
  (skill-id uint)
  (prerequisite-id uint)
  (timestamp uint))
  (begin
    (asserts! (is-some (map-get? skills { skill-id: skill-id })) err-not-found)
    (asserts! (is-some (map-get? skills { skill-id: prerequisite-id })) err-not-found)
    (asserts! (not (is-eq skill-id prerequisite-id)) err-invalid-input)
    (asserts! (is-none (map-get? prerequisites { skill-id: skill-id, prerequisite-id: prerequisite-id })) err-prerequisite-exists)
    
    (map-set prerequisites
      { skill-id: skill-id, prerequisite-id: prerequisite-id }
      {
        required: true,
        added-at: timestamp
      }
    )
    (var-set prerequisite-count (+ (var-get prerequisite-count) u1))
    (ok true)
  )
)

;; Remove a prerequisite
(define-public (remove-prerequisite (skill-id uint) (prerequisite-id uint))
  (let
    (
      (skill (unwrap! (map-get? skills { skill-id: skill-id }) err-not-found))
      (prereq (unwrap! (map-get? prerequisites { skill-id: skill-id, prerequisite-id: prerequisite-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by skill)) err-unauthorized)
    (ok (map-delete prerequisites { skill-id: skill-id, prerequisite-id: prerequisite-id }))
  )
)

;; Add a new content version
(define-public (add-content-version
  (skill-id uint)
  (content-hash (string-ascii 64))
  (description (string-ascii 200))
  (timestamp uint))
  (let
    (
      (skill (unwrap! (map-get? skills { skill-id: skill-id }) err-not-found))
      (version-info (unwrap! (map-get? skill-versions { skill-id: skill-id }) err-not-found))
      (new-version (+ (get total-versions version-info) u1))
    )
    (asserts! (is-eq tx-sender (get created-by skill)) err-unauthorized)
    
    ;; Store new version
    (map-set content-versions
      { skill-id: skill-id, version: new-version }
      {
        content-hash: content-hash,
        description: description,
        created-at: timestamp,
        created-by: tx-sender
      }
    )
    
    ;; Update version tracking
    (map-set skill-versions
      { skill-id: skill-id }
      {
        current-version: new-version,
        total-versions: new-version
      }
    )
    
    ;; Update skill's updated-at timestamp
    (map-set skills
      { skill-id: skill-id }
      (merge skill { updated-at: timestamp })
    )
    
    (var-set version-count (+ (var-get version-count) u1))
    (ok new-version)
  )
)

;; Update skill metadata
(define-public (update-skill-metadata
  (skill-id uint)
  (description (string-ascii 500))
  (difficulty uint)
  (timestamp uint))
  (let
    (
      (skill (unwrap! (map-get? skills { skill-id: skill-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by skill)) err-unauthorized)
    (asserts! (and (>= difficulty u1) (<= difficulty u10)) err-invalid-input)
    
    (map-set skills
      { skill-id: skill-id }
      (merge skill {
        description: description,
        difficulty: difficulty,
        updated-at: timestamp
      })
    )
    (ok true)
  )
)

;; Deactivate skill
(define-public (deactivate-skill (skill-id uint) (timestamp uint))
  (let
    (
      (skill (unwrap! (map-get? skills { skill-id: skill-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get created-by skill)) err-unauthorized)
    (map-set skills
      { skill-id: skill-id }
      (merge skill {
        active: false,
        updated-at: timestamp
      })
    )
    (ok true)
  )
)

;; Check if path exists between two skills
(define-read-only (has-prerequisite (skill-id uint) (prerequisite-id uint))
  (ok (is-some (map-get? prerequisites { skill-id: skill-id, prerequisite-id: prerequisite-id })))
)

;; Get prerequisite count for a skill
(define-read-only (count-prerequisites (skill-id uint))
  (ok (var-get prerequisite-count))
)

;; Check if tag is associated with skill
(define-read-only (has-tag (tag (string-ascii 50)) (skill-id uint))
  (let
    (
      (skill (unwrap! (map-get? skills { skill-id: skill-id }) err-not-found))
      (tags (get tags skill))
    )
    (ok (is-some (index-of tags tag)))
  )
)

;; title: content-graph
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

