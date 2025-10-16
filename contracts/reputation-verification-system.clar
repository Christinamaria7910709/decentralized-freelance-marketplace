;; reputation-verification-system
;; Manages reputation tracking and verification for freelancers and clients

(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_RATING (err u102))
(define-constant ERR_ALREADY_RATED (err u103))
(define-constant ERR_INSUFFICIENT_PROJECTS (err u104))

;; Data maps for storing reputation information
(define-map freelancer-profiles
    { address: principal }
    {
        completed-projects: uint,
        total-ratings: uint,
        rating-sum: uint,
        skills: (list 10 (string-ascii 50)),
        verified: bool
    }
)

(define-map client-profiles
    { address: principal }
    {
        completed-projects: uint,
        total-ratings: uint,
        rating-sum: uint,
        verified: bool
    }
)

(define-map project-ratings
    { project-id: uint }
    {
        client-rating: (optional uint),
        freelancer-rating: (optional uint),
        client-review: (optional (string-ascii 200)),
        freelancer-review: (optional (string-ascii 200))
    }
)

(define-map skill-endorsements
    { freelancer: principal, skill: (string-ascii 50) }
    { count: uint }
)

;; Read-only functions
(define-read-only (get-freelancer-profile (address principal))
    (map-get? freelancer-profiles { address: address })
)

(define-read-only (get-client-profile (address principal))
    (map-get? client-profiles { address: address })
)

(define-read-only (get-project-ratings (project-id uint))
    (map-get? project-ratings { project-id: project-id })
)

(define-read-only (get-skill-endorsements (freelancer principal) (skill (string-ascii 50)))
    (default-to { count: u0 }
        (map-get? skill-endorsements { freelancer: freelancer, skill: skill })
    )
)

;; Initialize freelancer profile
(define-public (initialize-freelancer-profile)
    (let
        (
            (profile {
                completed-projects: u0,
                total-ratings: u0,
                rating-sum: u0,
                skills: (list),
                verified: false
            })
        )
        (map-set freelancer-profiles
            { address: tx-sender }
            profile
        )
        (ok true)
    )
)

;; Initialize client profile
(define-public (initialize-client-profile)
    (let
        (
            (profile {
                completed-projects: u0,
                total-ratings: u0,
                rating-sum: u0,
                verified: false
            })
        )
        (map-set client-profiles
            { address: tx-sender }
            profile
        )
        (ok true)
    )
)

;; Add project rating and review
(define-public (add-project-rating
        (project-id uint)
        (is-client bool)
        (rating uint)
        (review (optional (string-ascii 200)))
    )
    (let
        (
            (existing-ratings (unwrap! (get-project-ratings project-id) ERR_NOT_FOUND))
        )
        ;; Validate rating value (1-5)
        (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
        
        ;; Update project ratings
        (if is-client
            (begin
                (asserts! (is-none (get client-rating existing-ratings)) ERR_ALREADY_RATED)
                (map-set project-ratings
                    { project-id: project-id }
                    (merge existing-ratings
                        {
                            client-rating: (some rating),
                            client-review: review
                        }
                    )
                )
            )
            (begin
                (asserts! (is-none (get freelancer-rating existing-ratings)) ERR_ALREADY_RATED)
                (map-set project-ratings
                    { project-id: project-id }
                    (merge existing-ratings
                        {
                            freelancer-rating: (some rating),
                            freelancer-review: review
                        }
                    )
                )
            )
        )
        (ok true)
    )
)

;; Add or update freelancer skills
(define-public (update-freelancer-skills (skills (list 10 (string-ascii 50))))
    (let
        (
            (profile (unwrap! (get-freelancer-profile tx-sender) ERR_NOT_FOUND))
        )
        (map-set freelancer-profiles
            { address: tx-sender }
            (merge profile { skills: skills })
        )
        (ok true)
    )
)

;; Endorse a freelancer's skill
(define-public (endorse-skill (freelancer principal) (skill (string-ascii 50)))
    (let
        (
            (profile (unwrap! (get-freelancer-profile freelancer) ERR_NOT_FOUND))
            (current-endorsements (get-skill-endorsements freelancer skill))
        )
        (asserts! (not (is-eq tx-sender freelancer)) ERR_UNAUTHORIZED)
        (map-set skill-endorsements
            { freelancer: freelancer, skill: skill }
            { count: (+ (get count current-endorsements) u1) }
        )
        (ok true)
    )
)

;; Calculate trust score (0-100)
(define-read-only (calculate-trust-score (address principal) (is-client bool))
    (let
        (
            (profile
                (if is-client
                    (unwrap! (get-client-profile address) ERR_NOT_FOUND)
                    (unwrap! (get-freelancer-profile address) ERR_NOT_FOUND)
                )
            )
            (completed-projects (get completed-projects profile))
            (total-ratings (get total-ratings profile))
            (rating-sum (get rating-sum profile))
            (avg-rating (if (> total-ratings u0)
                (/ (* rating-sum u100) (* total-ratings u5))
                u0
            ))
            (project-weight (if (>= completed-projects u10) u100
                (/ (* completed-projects u100) u10)
            ))
        )
        (ok (/ (+ avg-rating project-weight) u2))
    )
)

;; Verify profile (requires minimum completed projects)
(define-public (verify-profile (address principal) (is-client bool))
    (let
        (
            (min-projects u5)
        )
        (if is-client
            (let
                ((profile (unwrap! (get-client-profile address) ERR_NOT_FOUND)))
                (asserts! (>= (get completed-projects profile) min-projects) ERR_INSUFFICIENT_PROJECTS)
                (map-set client-profiles
                    { address: address }
                    (merge profile { verified: true })
                )
                (ok true)
            )
            (let
                ((profile (unwrap! (get-freelancer-profile address) ERR_NOT_FOUND)))
                (asserts! (>= (get completed-projects profile) min-projects) ERR_INSUFFICIENT_PROJECTS)
                (map-set freelancer-profiles
                    { address: address }
                    (merge profile { verified: true })
                )
                (ok true)
            )
        )
    )
)


;; title: reputation-verification-system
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

