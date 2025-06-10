(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-percentage (err u101))
(define-constant err-insufficient-funds (err u102))
(define-constant err-recipient-not-found (err u103))
(define-constant err-invalid-recipient (err u104))
(define-constant err-payment-failed (err u105))
(define-constant err-no-recipients (err u106))
(define-constant err-duplicate-recipient (err u107))

(define-map recipients principal uint)
(define-data-var total-percentage uint u0)
(define-data-var recipient-count uint u0)
(define-data-var total-received uint u0)
(define-data-var total-distributed uint u0)

(define-read-only (get-contract-owner)
  contract-owner
)

(define-read-only (get-recipient-percentage (recipient principal))
  (default-to u0 (map-get? recipients recipient))
)

(define-read-only (get-total-percentage)
  (var-get total-percentage)
)

(define-read-only (get-recipient-count)
  (var-get recipient-count)
)

(define-read-only (get-total-received)
  (var-get total-received)
)

(define-read-only (get-total-distributed)
  (var-get total-distributed)
)

(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (calculate-share (amount uint) (percentage uint))
  (/ (* amount percentage) u100)
)

(define-read-only (is-recipient (address principal))
  (is-some (map-get? recipients address))
)

(define-read-only (get-all-recipients-info)
  {
    total-percentage: (var-get total-percentage),
    recipient-count: (var-get recipient-count),
    contract-balance: (stx-get-balance (as-contract tx-sender))
  }
)

(define-public (add-recipient (recipient principal) (percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> percentage u0) err-invalid-percentage)
    (asserts! (<= percentage u100) err-invalid-percentage)
    (asserts! (is-none (map-get? recipients recipient)) err-duplicate-recipient)
    (asserts! (<= (+ (var-get total-percentage) percentage) u100) err-invalid-percentage)
    
    (map-set recipients recipient percentage)
    (var-set total-percentage (+ (var-get total-percentage) percentage))
    (var-set recipient-count (+ (var-get recipient-count) u1))
    (ok true)
  )
)

(define-public (remove-recipient (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? recipients recipient)) err-recipient-not-found)
    
    (let ((percentage (unwrap-panic (map-get? recipients recipient))))
      (map-delete recipients recipient)
      (var-set total-percentage (- (var-get total-percentage) percentage))
      (var-set recipient-count (- (var-get recipient-count) u1))
      (ok true)
    )
  )
)

(define-public (update-recipient-percentage (recipient principal) (new-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-percentage u0) err-invalid-percentage)
    (asserts! (<= new-percentage u100) err-invalid-percentage)
    (asserts! (is-some (map-get? recipients recipient)) err-recipient-not-found)
    
    (let ((old-percentage (unwrap-panic (map-get? recipients recipient))))
      (asserts! (<= (+ (- (var-get total-percentage) old-percentage) new-percentage) u100) err-invalid-percentage)
      
      (map-set recipients recipient new-percentage)
      (var-set total-percentage (+ (- (var-get total-percentage) old-percentage) new-percentage))
      (ok true)
    )
  )
)

(define-public (receive-payment)
  (let ((amount (stx-get-balance tx-sender)))
    (asserts! (> amount u0) err-insufficient-funds)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-received (+ (var-get total-received) amount))
    (ok amount)
  )
)

(define-public (distribute-to-recipient (recipient principal))
  (begin
    (asserts! (is-some (map-get? recipients recipient)) err-recipient-not-found)
    
    (let (
      (contract-balance (stx-get-balance (as-contract tx-sender)))
      (percentage (unwrap-panic (map-get? recipients recipient)))
      (share (calculate-share contract-balance percentage))
    )
      (asserts! (> share u0) err-insufficient-funds)
      (try! (as-contract (stx-transfer? share tx-sender recipient)))
      (var-set total-distributed (+ (var-get total-distributed) share))
      (ok share)
    )
  )
)

(define-public (distribute-all)
  (let ((contract-balance (stx-get-balance (as-contract tx-sender))))
    (asserts! (> contract-balance u0) err-insufficient-funds)
    (asserts! (> (var-get recipient-count) u0) err-no-recipients)
    (ok contract-balance)
  )
)

(define-public (distribute-amount (amount uint))
  (begin
    (asserts! (> amount u0) err-insufficient-funds)
    (asserts! (> (var-get recipient-count) u0) err-no-recipients)
    (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) err-insufficient-funds)
    (ok amount)
  )
)

(define-public (emergency-withdraw)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let ((balance (stx-get-balance (as-contract tx-sender))))
      (asserts! (> balance u0) err-insufficient-funds)
      (try! (as-contract (stx-transfer? balance tx-sender contract-owner)))
      (ok balance)
    )
  )
)

(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) err-insufficient-funds)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-received (+ (var-get total-received) amount))
    (ok amount)
  )
)

(define-public (get-recipient-share (recipient principal) (total-amount uint))
  (match (map-get? recipients recipient)
    percentage (ok (calculate-share total-amount percentage))
    err-recipient-not-found
  )
)

(define-public (batch-distribute (recipients-list (list 10 principal)))
  (begin
    (asserts! (> (len recipients-list) u0) err-no-recipients)
    (let ((contract-balance (stx-get-balance (as-contract tx-sender))))
      (asserts! (> contract-balance u0) err-insufficient-funds)
      (ok (map distribute-single recipients-list))
    )
  )
)

(define-private (distribute-single (recipient principal))
  (match (map-get? recipients recipient)
    percentage 
      (let (
        (contract-balance (stx-get-balance (as-contract tx-sender)))
        (share (calculate-share contract-balance percentage))
      )
        (if (> share u0)
          (match (as-contract (stx-transfer? share tx-sender recipient))
            success (begin
              (var-set total-distributed (+ (var-get total-distributed) share))
              share
            )
            error u0
          )
          u0
        )
      )
    u0
  )
)