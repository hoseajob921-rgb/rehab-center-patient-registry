;; title: rehab_center_patient_registry
;; version: 1.0.0
;; summary: Smart contract for Rehab Center Patient Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-patients uint u0)

(define-map patients
  { patient-id: uint }
  {
    name: (string-ascii 100),
    age: uint,
    condition: (string-ascii 100),
    admission-date: uint,
    status: (string-ascii 20),
    therapist: principal
  }
)

(define-map patient-medical-history
  { patient-id: uint }
  {
    medications: (string-ascii 500),
    allergies: (string-ascii 200),
    notes: (string-ascii 500)
  }
)

(define-map therapist-assignments
  { therapist: principal }
  { patient-count: uint }
)

(define-read-only (get-patient (patient-id uint))
  (map-get? patients { patient-id: patient-id })
)

(define-read-only (get-patient-history (patient-id uint))
  (map-get? patient-medical-history { patient-id: patient-id })
)

(define-read-only (get-therapist-load (therapist principal))
  (map-get? therapist-assignments { therapist: therapist })
)

(define-public (register-patient 
  (patient-id uint)
  (name (string-ascii 100))
  (age uint)
  (condition (string-ascii 100))
  (therapist principal)
)
  (let ((current-total (var-get total-patients)))
    (if (is-eq (map-get? patients { patient-id: patient-id }) none)
      (begin
        (map-set patients
          { patient-id: patient-id }
          {
            name: name,
            age: age,
            condition: condition,
            admission-date: burn-block-height,
            status: "active",
            therapist: therapist
          }
        )
        (map-set patient-medical-history
          { patient-id: patient-id }
          {
            medications: "none",
            allergies: "none",
            notes: "initial admission"
          }
        )
        (var-set total-patients (+ current-total u1))
        (ok true)
      )
      (err ERR-ALREADY-EXISTS)
    )
  )
)

(define-public (update-patient-status
  (patient-id uint)
  (new-status (string-ascii 20))
)
  (if (is-eq tx-sender (var-get contract-owner))
    (match (map-get? patients { patient-id: patient-id })
      patient-data
        (begin
          (map-set patients
            { patient-id: patient-id }
            (merge patient-data { status: new-status })
          )
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (update-medical-history
  (patient-id uint)
  (medications (string-ascii 500))
  (allergies (string-ascii 200))
  (notes (string-ascii 500))
)
  (match (map-get? patients { patient-id: patient-id })
    patient-data
      (if (is-eq tx-sender (get therapist patient-data))
        (begin
          (map-set patient-medical-history
            { patient-id: patient-id }
            {
              medications: medications,
              allergies: allergies,
              notes: notes
            }
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (assign-therapist
  (patient-id uint)
  (new-therapist principal)
)
  (if (is-eq tx-sender (var-get contract-owner))
    (match (map-get? patients { patient-id: patient-id })
      patient-data
        (begin
          (map-set patients
            { patient-id: patient-id }
            (merge patient-data { therapist: new-therapist })
          )
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (discharge-patient (patient-id uint))
  (if (is-eq tx-sender (var-get contract-owner))
    (update-patient-status patient-id "discharged")
    (err ERR-UNAUTHORIZED)
  )
)
