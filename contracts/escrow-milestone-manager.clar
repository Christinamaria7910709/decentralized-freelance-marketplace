;; escrow-milestone-manager
;; Handles escrow creation, milestone payments, and project management

(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_PROJECT_NOT_FOUND (err u102))
(define-constant ERR_MILESTONE_NOT_FOUND (err u103))
(define-constant ERR_INVALID_STATE (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))

;; Project status enum
(define-data-var project-status-map (string-ascii 20) "ACTIVE")

;; Data maps for storing project and milestone information
(define-map projects
    { project-id: uint }
    {
        client: principal,
        freelancer: principal,
        total-amount: uint,
        remaining-amount: uint,
        status: (string-ascii 20),
        milestone-count: uint
    }
)

(define-map milestones
    { project-id: uint, milestone-id: uint }
    {
        amount: uint,
        description: (string-ascii 100),
        status: (string-ascii 20),
        deadline: uint
    }
)

;; Counter for generating unique project IDs
(define-data-var project-id-counter uint u0)

;; Read-only functions
(define-read-only (get-project (project-id uint))
    (map-get? projects { project-id: project-id })
)

(define-read-only (get-milestone (project-id uint) (milestone-id uint))
    (map-get? milestones { project-id: project-id, milestone-id: milestone-id })
)

;; Create a new project with escrow
(define-public (create-project (freelancer principal) (total-amount uint) (milestone-count uint))
    (let
        (
            (new-project-id (+ (var-get project-id-counter) u1))
        )
        (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
        (map-set projects
            { project-id: new-project-id }
            {
                client: tx-sender,
                freelancer: freelancer,
                total-amount: total-amount,
                remaining-amount: total-amount,
                status: "ACTIVE",
                milestone-count: milestone-count
            }
        )
        (var-set project-id-counter new-project-id)
        (ok new-project-id)
    )
)

;; Add milestone to project
(define-public (add-milestone (project-id uint) (amount uint) (description (string-ascii 100)) (deadline uint))
    (let
        (
            (project (unwrap! (get-project project-id) ERR_PROJECT_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get client project)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status project) "ACTIVE") ERR_INVALID_STATE)
        (map-set milestones
            { project-id: project-id, milestone-id: (get milestone-count project) }
            {
                amount: amount,
                description: description,
                status: "PENDING",
                deadline: deadline
            }
        )
        (ok true)
    )
)

;; Complete milestone and release payment
(define-public (complete-milestone (project-id uint) (milestone-id uint))
    (let
        (
            (project (unwrap! (get-project project-id) ERR_PROJECT_NOT_FOUND))
            (milestone (unwrap! (get-milestone project-id milestone-id) ERR_MILESTONE_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get client project)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status milestone) "PENDING") ERR_INVALID_STATE)
        (asserts! (<= (get amount milestone) (get remaining-amount project)) ERR_INSUFFICIENT_FUNDS)
        
        ;; Update milestone status
        (map-set milestones
            { project-id: project-id, milestone-id: milestone-id }
            (merge milestone { status: "COMPLETED" })
        )
        
        ;; Update project remaining amount
        (map-set projects
            { project-id: project-id }
            (merge project
                { remaining-amount: (- (get remaining-amount project) (get amount milestone)) }
            )
        )
        
        ;; Transfer payment to freelancer
        (as-contract
            (stx-transfer? (get amount milestone) tx-sender (get freelancer project))
        )
    )
)

;; Cancel project and refund remaining amount
(define-public (cancel-project (project-id uint))
    (let
        (
            (project (unwrap! (get-project project-id) ERR_PROJECT_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get client project)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status project) "ACTIVE") ERR_INVALID_STATE)
        
        ;; Update project status
        (map-set projects
            { project-id: project-id }
            (merge project { status: "CANCELLED" })
        )
        
        ;; Refund remaining amount to client
        (as-contract
            (stx-transfer? (get remaining-amount project) tx-sender (get client project))
        )
    )
)

;; Check if deadline is passed
(define-read-only (is-deadline-passed (project-id uint) (milestone-id uint))
    (let
        (
            (milestone (unwrap! (get-milestone project-id milestone-id) ERR_MILESTONE_NOT_FOUND))
        )
        (ok (>= burn-block-height (get deadline milestone)))
    )
)

;; Get total locked amount in contract
(define-read-only (get-total-locked-amount)
    (stx-get-balance (as-contract tx-sender))
)


;; title: escrow-milestone-manager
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

