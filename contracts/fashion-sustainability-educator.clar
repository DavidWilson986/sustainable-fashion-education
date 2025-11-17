;; Fashion Sustainability Educator Smart Contract
;; Manages sustainable fashion education programs, instructor coordination,
;; clothing repair workshops, and circular fashion resource sharing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-inactive (err u105))
(define-constant err-full (err u106))

;; Data Variables
(define-data-var platform-active bool true)
(define-data-var total-instructors uint u0)
(define-data-var total-programs uint u0)
(define-data-var total-workshops uint u0)
(define-data-var total-learners uint u0)

;; Data Maps

;; Instructor Registry
(define-map instructors
    principal
    {
        name: (string-ascii 100),
        specialization: (string-ascii 100),
        certification: (string-ascii 200),
        active: bool,
        workshops-taught: uint,
        rating: uint,
        registered-at: uint
    }
)

;; Education Programs
(define-map education-programs
    uint
    {
        program-name: (string-ascii 150),
        coordinator: principal,
        description: (string-ascii 500),
        duration-weeks: uint,
        enrolled-count: uint,
        max-capacity: uint,
        active: bool,
        created-at: uint
    }
)

;; Workshops
(define-map workshops
    uint
    {
        workshop-title: (string-ascii 150),
        instructor: principal,
        workshop-type: (string-ascii 50),
        max-attendees: uint,
        current-attendees: uint,
        scheduled-date: uint,
        completed: bool,
        materials-provided: bool
    }
)

;; Learner Progress
(define-map learner-progress
    principal
    {
        learner-name: (string-ascii 100),
        workshops-attended: uint,
        skills-acquired: uint,
        certification-level: uint,
        last-activity: uint,
        active: bool
    }
)

;; Resource Library
(define-map resource-library
    uint
    {
        resource-title: (string-ascii 150),
        resource-type: (string-ascii 50),
        contributor: principal,
        description: (string-ascii 500),
        access-count: uint,
        uploaded-at: uint
    }
)

;; Advocacy Campaigns
(define-map advocacy-campaigns
    uint
    {
        campaign-name: (string-ascii 150),
        organizer: principal,
        focus-area: (string-ascii 200),
        participants: uint,
        start-date: uint,
        end-date: uint,
        active: bool
    }
)

;; Skill Certifications
(define-map skill-certifications
    { learner: principal, skill-id: uint }
    {
        skill-name: (string-ascii 100),
        certified-by: principal,
        certification-date: uint,
        level: uint
    }
)

;; Read-only functions

(define-read-only (get-instructor (instructor principal))
    (ok (map-get? instructors instructor))
)

(define-read-only (get-education-program (program-id uint))
    (ok (map-get? education-programs program-id))
)

(define-read-only (get-workshop (workshop-id uint))
    (ok (map-get? workshops workshop-id))
)

(define-read-only (get-learner-progress (learner principal))
    (ok (map-get? learner-progress learner))
)

(define-read-only (get-resource (resource-id uint))
    (ok (map-get? resource-library resource-id))
)

(define-read-only (get-advocacy-campaign (campaign-id uint))
    (ok (map-get? advocacy-campaigns campaign-id))
)

(define-read-only (get-skill-certification (learner principal) (skill-id uint))
    (ok (map-get? skill-certifications { learner: learner, skill-id: skill-id }))
)

(define-read-only (get-platform-stats)
    (ok {
        active: (var-get platform-active),
        total-instructors: (var-get total-instructors),
        total-programs: (var-get total-programs),
        total-workshops: (var-get total-workshops),
        total-learners: (var-get total-learners)
    })
)

;; Public functions

;; Register as instructor
(define-public (register-instructor (name (string-ascii 100)) (specialization (string-ascii 100)) (certification (string-ascii 200)))
    (let
        (
            (instructor tx-sender)
        )
        (asserts! (var-get platform-active) err-inactive)
        (asserts! (is-none (map-get? instructors instructor)) err-already-exists)
        
        (map-set instructors instructor {
            name: name,
            specialization: specialization,
            certification: certification,
            active: true,
            workshops-taught: u0,
            rating: u50,
            registered-at: stacks-block-height
        })
        
        (var-set total-instructors (+ (var-get total-instructors) u1))
        (ok true)
    )
)

;; Create education program
(define-public (create-education-program (program-name (string-ascii 150)) (description (string-ascii 500)) (duration-weeks uint) (max-capacity uint))
    (let
        (
            (program-id (+ (var-get total-programs) u1))
            (instructor-data (unwrap! (map-get? instructors tx-sender) err-not-found))
        )
        (asserts! (get active instructor-data) err-unauthorized)
        (asserts! (> max-capacity u0) err-invalid-input)
        
        (map-set education-programs program-id {
            program-name: program-name,
            coordinator: tx-sender,
            description: description,
            duration-weeks: duration-weeks,
            enrolled-count: u0,
            max-capacity: max-capacity,
            active: true,
            created-at: stacks-block-height
        })
        
        (var-set total-programs program-id)
        (ok program-id)
    )
)

;; Schedule workshop
(define-public (schedule-workshop (workshop-title (string-ascii 150)) (workshop-type (string-ascii 50)) (max-attendees uint) (scheduled-date uint))
    (let
        (
            (workshop-id (+ (var-get total-workshops) u1))
            (instructor-data (unwrap! (map-get? instructors tx-sender) err-not-found))
        )
        (asserts! (get active instructor-data) err-unauthorized)
        (asserts! (> max-attendees u0) err-invalid-input)
        
        (map-set workshops workshop-id {
            workshop-title: workshop-title,
            instructor: tx-sender,
            workshop-type: workshop-type,
            max-attendees: max-attendees,
            current-attendees: u0,
            scheduled-date: scheduled-date,
            completed: false,
            materials-provided: false
        })
        
        (var-set total-workshops workshop-id)
        (ok workshop-id)
    )
)

;; Enroll in workshop
(define-public (enroll-workshop (workshop-id uint))
    (let
        (
            (workshop (unwrap! (map-get? workshops workshop-id) err-not-found))
            (current-count (get current-attendees workshop))
        )
        (asserts! (not (get completed workshop)) err-invalid-input)
        (asserts! (< current-count (get max-attendees workshop)) err-full)
        
        (map-set workshops workshop-id
            (merge workshop {
                current-attendees: (+ current-count u1)
            })
        )
        
        ;; Update learner progress
        (match (map-get? learner-progress tx-sender)
            learner-data
                (map-set learner-progress tx-sender
                    (merge learner-data {
                        workshops-attended: (+ (get workshops-attended learner-data) u1),
                        last-activity: stacks-block-height
                    })
                )
            (var-set total-learners (+ (var-get total-learners) u1))
        )
        
        (ok true)
    )
)

;; Register as learner
(define-public (register-learner (learner-name (string-ascii 100)))
    (begin
        (asserts! (var-get platform-active) err-inactive)
        (asserts! (is-none (map-get? learner-progress tx-sender)) err-already-exists)
        
        (map-set learner-progress tx-sender {
            learner-name: learner-name,
            workshops-attended: u0,
            skills-acquired: u0,
            certification-level: u0,
            last-activity: stacks-block-height,
            active: true
        })
        
        (var-set total-learners (+ (var-get total-learners) u1))
        (ok true)
    )
)

;; Complete workshop
(define-public (complete-workshop (workshop-id uint))
    (let
        (
            (workshop (unwrap! (map-get? workshops workshop-id) err-not-found))
            (instructor-data (unwrap! (map-get? instructors tx-sender) err-not-found))
        )
        (asserts! (is-eq tx-sender (get instructor workshop)) err-unauthorized)
        (asserts! (not (get completed workshop)) err-invalid-input)
        
        (map-set workshops workshop-id
            (merge workshop { completed: true })
        )
        
        (map-set instructors tx-sender
            (merge instructor-data {
                workshops-taught: (+ (get workshops-taught instructor-data) u1)
            })
        )
        
        (ok true)
    )
)

;; Add resource to library
(define-public (add-resource (resource-title (string-ascii 150)) (resource-type (string-ascii 50)) (description (string-ascii 500)))
    (let
        (
            (resource-id (+ (var-get total-programs) u1))
        )
        (asserts! (var-get platform-active) err-inactive)
        
        (map-set resource-library resource-id {
            resource-title: resource-title,
            resource-type: resource-type,
            contributor: tx-sender,
            description: description,
            access-count: u0,
            uploaded-at: stacks-block-height
        })
        
        (ok resource-id)
    )
)

;; Create advocacy campaign
(define-public (create-advocacy-campaign (campaign-name (string-ascii 150)) (focus-area (string-ascii 200)) (start-date uint) (end-date uint))
    (let
        (
            (campaign-id (+ (var-get total-programs) u1))
            (instructor-data (unwrap! (map-get? instructors tx-sender) err-not-found))
        )
        (asserts! (get active instructor-data) err-unauthorized)
        (asserts! (< start-date end-date) err-invalid-input)
        
        (map-set advocacy-campaigns campaign-id {
            campaign-name: campaign-name,
            organizer: tx-sender,
            focus-area: focus-area,
            participants: u0,
            start-date: start-date,
            end-date: end-date,
            active: true
        })
        
        (ok campaign-id)
    )
)

;; Issue skill certification
(define-public (certify-skill (learner principal) (skill-id uint) (skill-name (string-ascii 100)) (level uint))
    (let
        (
            (instructor-data (unwrap! (map-get? instructors tx-sender) err-not-found))
            (learner-data (unwrap! (map-get? learner-progress learner) err-not-found))
        )
        (asserts! (get active instructor-data) err-unauthorized)
        (asserts! (<= level u5) err-invalid-input)
        
        (map-set skill-certifications { learner: learner, skill-id: skill-id } {
            skill-name: skill-name,
            certified-by: tx-sender,
            certification-date: stacks-block-height,
            level: level
        })
        
        (map-set learner-progress learner
            (merge learner-data {
                skills-acquired: (+ (get skills-acquired learner-data) u1),
                certification-level: level
            })
        )
        
        (ok true)
    )
)

;; Admin: Toggle platform
(define-public (toggle-platform)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set platform-active (not (var-get platform-active)))
        (ok (var-get platform-active))
    )
)

;; Admin: Update instructor status
(define-public (update-instructor-status (instructor principal) (active bool))
    (let
        (
            (instructor-data (unwrap! (map-get? instructors instructor) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set instructors instructor
            (merge instructor-data { active: active })
        )
        (ok true)
    )
)

