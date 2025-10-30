;; adaptive-engine.clar
;; Adaptive learning engine with mastery estimates, spaced repetition, and personalized assessments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))

;; Spaced repetition constants
(define-constant min-interval u1)
(define-constant max-interval u180)
(define-constant initial-interval u1)
(define-constant base-ease-factor u250)

;; Data Variables
(define-data-var learner-count uint u0)
(define-data-var assessment-count uint u0)

;; Data Maps

;; Learner progress for each skill
(define-map learner-progress
  { learner: principal, skill-id: uint }
  {
    mastery-level: uint,
    total-assessments: uint,
    successful-assessments: uint,
    current-streak: uint,
    longest-streak: uint,
    last-review: uint,
    next-review: uint,
    interval-days: uint,
    ease-factor: uint
  }
)

;; Assessment records
(define-map assessments
  { assessment-id: uint }
  {
    learner: principal,
    skill-id: uint,
    score: uint,
    difficulty: uint,
    time-spent: uint,
    completed-at: uint
  }
)

;; Learner profiles
(define-map learner-profiles
  { learner: principal }
  {
    total-skills-started: uint,
    total-skills-mastered: uint,
    total-assessments: uint,
    average-accuracy: uint,
    joined-at: uint,
    last-active: uint
  }
)

;; Read-only functions

(define-read-only (get-learner-progress (learner principal) (skill-id uint))
  (ok (map-get? learner-progress { learner: learner, skill-id: skill-id }))
)

(define-read-only (get-assessment (assessment-id uint))
  (ok (map-get? assessments { assessment-id: assessment-id }))
)

(define-read-only (get-learner-profile (learner principal))
  (ok (map-get? learner-profiles { learner: learner }))
)

(define-read-only (get-assessment-count)
  (ok (var-get assessment-count))
)

;; Public functions

;; Record an assessment result
(define-public (record-assessment
  (skill-id uint)
  (score uint)
  (time-spent uint)
  (timestamp uint))
  (let
    (
      (new-assessment-id (+ (var-get assessment-count) u1))
      (progress (default-to
        {
          mastery-level: u0,
          total-assessments: u0,
          successful-assessments: u0,
          current-streak: u0,
          longest-streak: u0,
          last-review: timestamp,
          next-review: timestamp,
          interval-days: initial-interval,
          ease-factor: base-ease-factor
        }
        (map-get? learner-progress { learner: tx-sender, skill-id: skill-id })
      ))
      (difficulty (calculate-difficulty (get mastery-level progress)))
    )
    (asserts! (and (>= score u0) (<= score u100)) err-invalid-input)
    
    ;; Store assessment
    (map-set assessments
      { assessment-id: new-assessment-id }
      {
        learner: tx-sender,
        skill-id: skill-id,
        score: score,
        difficulty: difficulty,
        time-spent: time-spent,
        completed-at: timestamp
      }
    )
    
    ;; Update progress
    (unwrap! (update-learner-progress skill-id score timestamp progress) err-invalid-input)
    
    ;; Update profile
    (unwrap! (update-learner-profile timestamp) err-invalid-input)
    
    (var-set assessment-count new-assessment-id)
    (ok new-assessment-id)
  )
)

;; Helper: Calculate difficulty based on mastery
(define-private (calculate-difficulty (mastery uint))
  (if (< mastery u30)
    u1
    (if (< mastery u60)
      u2
      (if (< mastery u80)
        u3
        u4
      )
    )
  )
)

;; Helper: Update learner progress
(define-private (update-learner-progress (skill-id uint) (score uint) (timestamp uint) (progress (tuple
  (mastery-level uint)
  (total-assessments uint)
  (successful-assessments uint)
  (current-streak uint)
  (longest-streak uint)
  (last-review uint)
  (next-review uint)
  (interval-days uint)
  (ease-factor uint)
)))
  (let
    (
      (passed (>= score u70))
      (new-successful (if passed
                         (+ (get successful-assessments progress) u1)
                         (get successful-assessments progress)))
      (new-total (+ (get total-assessments progress) u1))
      (new-streak (if passed
                     (+ (get current-streak progress) u1)
                     u0))
      (new-mastery (calculate-new-mastery score (get mastery-level progress) new-total))
      (new-ease (calculate-ease-factor score (get ease-factor progress)))
      (new-interval (calculate-next-interval (get interval-days progress) new-ease passed))
    )
    (map-set learner-progress
      { learner: tx-sender, skill-id: skill-id }
      {
        mastery-level: new-mastery,
        total-assessments: new-total,
        successful-assessments: new-successful,
        current-streak: new-streak,
        longest-streak: (if (> new-streak (get longest-streak progress))
                           new-streak
                           (get longest-streak progress)),
        last-review: timestamp,
        next-review: (+ timestamp (* new-interval u86400)),
        interval-days: new-interval,
        ease-factor: new-ease
      }
    )
    (ok true)
  )
)

;; Helper: Calculate new mastery level
(define-private (calculate-new-mastery (score uint) (current-mastery uint) (total-assessments uint))
  (let
    (
      (weight-new (/ u100 (+ total-assessments u1)))
      (weight-old (- u100 weight-new))
      (weighted-avg (/ (+ (* current-mastery weight-old) (* score weight-new)) u100))
    )
    (if (> weighted-avg u100)
      u100
      weighted-avg
    )
  )
)

;; Helper: Calculate ease factor (SM-2 algorithm inspired)
(define-private (calculate-ease-factor (score uint) (current-ease uint))
  (let
    (
      (performance-factor (if (>= score u90) u20
                             (if (>= score u70) u0
                                 (if (>= score u50) u0
                                     u0))))
      (new-ease (if (>= score u70)
                   (+ current-ease performance-factor)
                   (if (< current-ease u30)
                      u130
                      (- current-ease u30))))
    )
    (if (< new-ease u130)
      u130
      (if (> new-ease u400)
        u400
        new-ease
      )
    )
  )
)

;; Helper: Calculate next interval
(define-private (calculate-next-interval (current-interval uint) (ease-factor uint) (passed bool))
  (let
    (
      (new-interval (if passed
                       (/ (* current-interval ease-factor) u100)
                       (if (> current-interval u1)
                          (/ current-interval u2)
                          u1)))
    )
    (if (< new-interval min-interval)
      min-interval
      (if (> new-interval max-interval)
        max-interval
        new-interval
      )
    )
  )
)

;; Helper: Update learner profile
(define-private (update-learner-profile (timestamp uint))
  (let
    (
      (profile (default-to
        {
          total-skills-started: u0,
          total-skills-mastered: u0,
          total-assessments: u0,
          average-accuracy: u0,
          joined-at: timestamp,
          last-active: timestamp
        }
        (map-get? learner-profiles { learner: tx-sender })
      ))
    )
    (map-set learner-profiles
      { learner: tx-sender }
      (merge profile {
        total-assessments: (+ (get total-assessments profile) u1),
        last-active: timestamp
      })
    )
    (ok true)
  )
)

;; Calculate next review time
(define-public (calculate-next-review
  (skill-id uint)
  (last-score uint)
  (current-interval uint)
  (timestamp uint))
  (let
    (
      (progress (unwrap! (map-get? learner-progress { learner: tx-sender, skill-id: skill-id }) err-not-found))
      (ease (get ease-factor progress))
      (passed (>= last-score u70))
      (new-interval (calculate-next-interval current-interval ease passed))
      (next-review-time (+ timestamp (* new-interval u86400)))
    )
    (ok { next-review: next-review-time, interval: new-interval })
  )
)

;; Get skills due for review
(define-read-only (is-due-for-review (learner principal) (skill-id uint) (current-time uint))
  (match (map-get? learner-progress { learner: learner, skill-id: skill-id })
    progress
      (ok (<= (get next-review progress) current-time))
    (ok false)
  )
)

;; Get mastery level
(define-read-only (get-mastery-level (learner principal) (skill-id uint))
  (match (map-get? learner-progress { learner: learner, skill-id: skill-id })
    progress
      (ok (get mastery-level progress))
    (ok u0)
  )
)

;; Get accuracy percentage
(define-read-only (get-accuracy (learner principal) (skill-id uint))
  (match (map-get? learner-progress { learner: learner, skill-id: skill-id })
    progress
      (let
        (
          (total (get total-assessments progress))
          (successful (get successful-assessments progress))
        )
        (if (is-eq total u0)
          (ok u0)
          (ok (/ (* successful u100) total))
        )
      )
    (ok u0)
  )
)

;; title: adaptive-engine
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

