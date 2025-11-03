(define-constant contract-owner tx-sender)
(define-constant status-open u0)
(define-constant status-paid u1)
(define-constant status-canceled u2)

(define-data-var last-request-id uint u0)

(define-map payment-requests
  { id: uint }
  { requester: principal, payer: principal, amount: uint, status: uint }
)

(define-public (create-request (payer principal) (amount uint))
  (if (> amount u0)
    (let ((new-id (+ (var-get last-request-id) u1)))
      (begin
        (var-set last-request-id new-id)
        (map-set payment-requests { id: new-id }
          { requester: tx-sender, payer: payer, amount: amount, status: status-open })
        (ok new-id)
      )
    )
    (err u100)
  )
)

(define-public (cancel-request (id uint))
  (match (map-get? payment-requests { id: id }) req
    (if (and (is-eq tx-sender (get requester req)) (is-eq (get status req) status-open))
      (begin
        (map-set payment-requests { id: id }
          { requester: (get requester req), payer: (get payer req), amount: (get amount req), status: status-canceled })
        (ok true)
      )
      (err u102)
    )
    (err u101)
  )
)

(define-public (pay-request (id uint))
  (match (map-get? payment-requests { id: id }) req
    (if (and (is-eq tx-sender (get payer req)) (is-eq (get status req) status-open))
      (match (stx-transfer? (get amount req) tx-sender (get requester req))
        success
          (begin
            (map-set payment-requests { id: id }
              { requester: (get requester req), payer: (get payer req), amount: (get amount req), status: status-paid })
            (ok true)
          )
        err-code (err err-code)
      )
      (err u103)
    )
    (err u101)
  )
)

(define-read-only (get-request (id uint))
  (map-get? payment-requests { id: id })
)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-percentage (err u101))
(define-constant err-insufficient-funds (err u102))
(define-constant err-recipient-not-found (err u103))
(define-constant err-invalid-recipient (err u104))
(define-constant err-payment-failed (err u105))
(define-constant err-no-recipients (err u106))
(define-constant err-duplicate-recipient (err u107))
(define-constant err-schedule-not-found (err u108))
(define-constant err-invalid-interval (err u109))
(define-constant err-schedule-not-ready (err u110))
(define-constant err-daily-limit-exceeded (err u111))
(define-constant err-recipient-limit-exceeded (err u112))
(define-constant err-transaction-limit-exceeded (err u113))
(define-constant err-invalid-limit (err u114))
(define-constant err-not-eligible (err u115))
(define-constant err-no-funds-available (err u116))
(define-constant err-withdrawal-disabled (err u117))

(define-map recipients principal uint)
(define-data-var total-percentage uint u0)
(define-data-var recipient-count uint u0)
(define-data-var total-received uint u0)
(define-data-var total-distributed uint u0)
(define-data-var schedule-counter uint u0)
(define-data-var transaction-counter uint u0)
(define-data-var daily-limit uint u0)
(define-data-var max-transaction-size uint u0)
(define-data-var current-day-block uint u0)
(define-data-var daily-spent uint u0)
(define-data-var withdrawal-enabled bool true)
(define-data-var last-balance-snapshot uint u0)

(define-map payment-schedules uint {
  recipient: principal,
  amount: uint,
  interval-blocks: uint,
  last-payment: uint,
  next-payment: uint,
  active: bool
})

(define-map payment-history uint {
  transaction-id: uint,
  recipient: principal,
  amount: uint,
  payment-type: (string-ascii 20),
  block-height: uint,
  timestamp: uint
})

(define-map recipient-limits principal uint)

(define-map recipient-withdrawals principal uint)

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

(define-read-only (get-schedule (schedule-id uint))
  (map-get? payment-schedules schedule-id)
)

(define-read-only (is-schedule-ready (schedule-id uint))
  (match (map-get? payment-schedules schedule-id)
    schedule (>= stacks-block-height (get next-payment schedule))
    false
  )
)

(define-read-only (get-transaction-history (transaction-id uint))
  (map-get? payment-history transaction-id)
)

(define-read-only (get-recipient-payment-count (recipient principal))
  (get count 
    (fold count-recipient-payments 
      (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) 
      {target: recipient, count: u0})))

(define-read-only (get-total-transaction-count)
  (var-get transaction-counter)
)

(define-private (count-recipient-payments (tx-id uint) (acc {target: principal, count: uint}))
  (match (map-get? payment-history tx-id)
    payment 
      (if (is-eq (get recipient payment) (get target acc))
        {target: (get target acc), count: (+ (get count acc) u1)}
        acc)
    acc
  )
)

(define-read-only (get-daily-limit)
  (var-get daily-limit)
)

(define-read-only (get-max-transaction-size)
  (var-get max-transaction-size)
)

(define-read-only (get-daily-spent)
  (var-get daily-spent)
)

(define-read-only (get-recipient-limit (recipient principal))
  (default-to u0 (map-get? recipient-limits recipient))
)

(define-read-only (get-remaining-daily-limit)
  (if (> (var-get daily-limit) u0)
    (- (var-get daily-limit) (var-get daily-spent))
    u0
  )
)

(define-read-only (get-withdrawal-status)
  (var-get withdrawal-enabled)
)

(define-read-only (get-total-withdrawn (recipient principal))
  (default-to u0 (map-get? recipient-withdrawals recipient))
)

(define-read-only (get-available-withdrawal (recipient principal))
  (let (
    (percentage (get-recipient-percentage recipient))
    (contract-balance (stx-get-balance (as-contract tx-sender)))
    (total-withdrawn (get-total-withdrawn recipient))
    (entitled-share (calculate-share contract-balance percentage))
  )
    (if (and (> percentage u0) (>= contract-balance total-withdrawn))
      (let ((available (- contract-balance total-withdrawn)))
        (calculate-share available percentage)
      )
      u0
    )
  )
)

(define-private (is-new-day)
  (let ((blocks-per-day u144))
    (>= (- stacks-block-height (var-get current-day-block)) blocks-per-day)
  )
)

(define-private (reset-daily-spending)
  (begin
    (var-set daily-spent u0)
    (var-set current-day-block stacks-block-height)
  )
)

(define-private (validate-payment-limits (recipient principal) (amount uint))
  (begin
    (if (is-new-day) (reset-daily-spending) true)
    
    (asserts! (or (is-eq (var-get max-transaction-size) u0) 
                  (<= amount (var-get max-transaction-size))) 
              err-transaction-limit-exceeded)
    
    (asserts! (or (is-eq (var-get daily-limit) u0) 
                  (<= (+ (var-get daily-spent) amount) (var-get daily-limit))) 
              err-daily-limit-exceeded)
    
    (let ((recipient-limit (get-recipient-limit recipient)))
      (asserts! (or (is-eq recipient-limit u0) (<= amount recipient-limit)) 
                err-recipient-limit-exceeded)
    )
    
    (ok true)
  )
)

(define-private (record-spending (amount uint))
  (var-set daily-spent (+ (var-get daily-spent) amount))
)

(define-private (record-payment (recipient principal) (amount uint) (payment-type (string-ascii 20)))
  (let ((tx-id (+ (var-get transaction-counter) u1)))
    (map-set payment-history tx-id {
      transaction-id: tx-id,
      recipient: recipient,
      amount: amount,
      payment-type: payment-type,
      block-height: stacks-block-height,
      timestamp: stacks-block-height
    })
    (var-set transaction-counter tx-id)
    tx-id
  )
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

(define-public (set-daily-limit (limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set daily-limit limit)
    (ok limit)
  )
)

(define-public (set-max-transaction-size (size uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set max-transaction-size size)
    (ok size)
  )
)

(define-public (set-recipient-limit (recipient principal) (limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set recipient-limits recipient limit)
    (ok limit)
  )
)

(define-public (remove-recipient-limit (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete recipient-limits recipient)
    (ok true)
  )
)

(define-public (toggle-withdrawals (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set withdrawal-enabled enabled)
    (ok enabled)
  )
)

(define-public (withdraw-entitlement)
  (let (
    (recipient tx-sender)
    (available (get-available-withdrawal recipient))
  )
    (asserts! (var-get withdrawal-enabled) err-withdrawal-disabled)
    (asserts! (is-recipient recipient) err-not-eligible)
    (asserts! (> available u0) err-no-funds-available)
    
    (try! (as-contract (stx-transfer? available tx-sender recipient)))
    (map-set recipient-withdrawals recipient 
      (+ (get-total-withdrawn recipient) available))
    (var-set total-distributed (+ (var-get total-distributed) available))
    (record-payment recipient available "withdrawal")
    (ok available)
  )
)

(define-public (withdraw-amount (amount uint))
  (let (
    (recipient tx-sender)
    (available (get-available-withdrawal recipient))
  )
    (asserts! (var-get withdrawal-enabled) err-withdrawal-disabled)
    (asserts! (is-recipient recipient) err-not-eligible)
    (asserts! (> amount u0) err-insufficient-funds)
    (asserts! (<= amount available) err-no-funds-available)
    
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (map-set recipient-withdrawals recipient 
      (+ (get-total-withdrawn recipient) amount))
    (var-set total-distributed (+ (var-get total-distributed) amount))
    (record-payment recipient amount "withdrawal")
    (ok amount)
  )
)

(define-public (reset-withdrawal-tracking (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete recipient-withdrawals recipient)
    (ok true)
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
      (try! (validate-payment-limits recipient share))
      (try! (as-contract (stx-transfer? share tx-sender recipient)))
      (var-set total-distributed (+ (var-get total-distributed) share))
      (record-spending share)
      (record-payment recipient share "direct")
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
          (match (validate-payment-limits recipient share)
            success-limits (match (as-contract (stx-transfer? share tx-sender recipient))
              success (begin
                (var-set total-distributed (+ (var-get total-distributed) share))
                (record-spending share)
                (record-payment recipient share "batch")
                share
              )
              error u0
            )
            error-limits u0
          )
          u0
        )
      )
    u0
  )
)

(define-public (create-payment-schedule (recipient principal) (amount uint) (interval-blocks uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-insufficient-funds)
    (asserts! (> interval-blocks u0) err-invalid-interval)
    
    (let ((schedule-id (+ (var-get schedule-counter) u1)))
      (map-set payment-schedules schedule-id {
        recipient: recipient,
        amount: amount,
        interval-blocks: interval-blocks,
        last-payment: u0,
        next-payment: (+ stacks-block-height interval-blocks),
        active: true
      })
      (var-set schedule-counter schedule-id)
      (ok schedule-id)
    )
  )
)

(define-public (execute-scheduled-payment (schedule-id uint))
  (match (map-get? payment-schedules schedule-id)
    schedule 
      (begin
        (asserts! (get active schedule) err-schedule-not-found)
        (asserts! (>= stacks-block-height (get next-payment schedule)) err-schedule-not-ready)
        (asserts! (<= (get amount schedule) (stx-get-balance (as-contract tx-sender))) err-insufficient-funds)
        
        (try! (validate-payment-limits (get recipient schedule) (get amount schedule)))
        (try! (as-contract (stx-transfer? (get amount schedule) tx-sender (get recipient schedule))))
        (var-set total-distributed (+ (var-get total-distributed) (get amount schedule)))
        (record-spending (get amount schedule))
        (record-payment (get recipient schedule) (get amount schedule) "scheduled")
        
        (map-set payment-schedules schedule-id (merge schedule {
          last-payment: stacks-block-height,
          next-payment: (+ stacks-block-height (get interval-blocks schedule))
        }))
        
        (ok (get amount schedule))
      )
    err-schedule-not-found
  )
)

(define-public (pause-schedule (schedule-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? payment-schedules schedule-id)
      schedule 
        (begin
          (map-set payment-schedules schedule-id (merge schedule { active: false }))
          (ok true)
        )
      err-schedule-not-found
    )
  )
)

(define-public (resume-schedule (schedule-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? payment-schedules schedule-id)
      schedule 
        (begin
          (map-set payment-schedules schedule-id (merge schedule { 
            active: true,
            next-payment: (+ stacks-block-height (get interval-blocks schedule))
          }))
          (ok true)
        )
      err-schedule-not-found
    )
  )
)
