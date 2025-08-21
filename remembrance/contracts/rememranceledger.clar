;; Remembrance Ledger - Digital Legacy Vault
;; A smart contract for storing encrypted memories, wills, and letters on Stacks blockchain

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_MEMORY_NOT_FOUND (err u101))
(define-constant ERR_INVALID_RECIPIENT (err u102))
(define-constant ERR_MEMORY_ALREADY_RELEASED (err u103))
(define-constant ERR_RELEASE_TIME_NOT_REACHED (err u104))
(define-constant ERR_INVALID_MEMORY_TYPE (err u105))
;; Added new error constants for input validation
(define-constant ERR_INVALID_INPUT (err u106))
(define-constant ERR_EMPTY_CONTENT (err u107))
(define-constant ERR_INVALID_FEE (err u108))

;; Data Variables
(define-data-var next-memory-id uint u1)
(define-data-var contract-fee uint u1000000) ;; 1 STX fee

;; Memory Types
(define-constant MEMORY_TYPE_LETTER u1)
(define-constant MEMORY_TYPE_WILL u2)
(define-constant MEMORY_TYPE_PHOTO u3)
(define-constant MEMORY_TYPE_VIDEO u4)
(define-constant MEMORY_TYPE_DOCUMENT u5)

;; Added validation constants
(define-constant MIN_TITLE_LENGTH u1)
(define-constant MAX_TITLE_LENGTH u100)
(define-constant MIN_DESCRIPTION_LENGTH u1)
(define-constant MAX_DESCRIPTION_LENGTH u500)
(define-constant MIN_CONTENT_LENGTH u1)
(define-constant MAX_CONTENT_LENGTH u2048)
(define-constant MIN_KEY_LENGTH u1)
(define-constant MAX_KEY_LENGTH u512)
(define-constant MAX_FEE u100000000) ;; 100 STX max fee

;; Data Maps
(define-map memories
  { memory-id: uint }
  {
    creator: principal,
    recipient: principal,
    memory-type: uint,
    encrypted-content: (string-ascii 2048),
    encrypted-key: (string-ascii 512),
    title: (string-ascii 100),
    description: (string-ascii 500),
    created-at: uint,
    release-time: uint,
    is-released: bool,
    access-count: uint
  }
)

(define-map user-memories
  { user: principal }
  { memory-ids: (list 100 uint) }
)

(define-map recipient-memories
  { recipient: principal }
  { memory-ids: (list 100 uint) }
)

(define-map memory-access-log
  { memory-id: uint, accessor: principal }
  { access-time: uint, access-count: uint }
)

;; Private Functions
(define-private (is-valid-memory-type (memory-type uint))
  (or 
    (is-eq memory-type MEMORY_TYPE_LETTER)
    (is-eq memory-type MEMORY_TYPE_WILL)
    (is-eq memory-type MEMORY_TYPE_PHOTO)
    (is-eq memory-type MEMORY_TYPE_VIDEO)
    (is-eq memory-type MEMORY_TYPE_DOCUMENT)
  )
)

;; Added input validation helper functions
(define-private (validate-string-input (input (string-ascii 2048)) (min-len uint) (max-len uint))
  (let ((input-len (len input)))
    (and (>= input-len min-len) (<= input-len max-len))
  )
)

(define-private (validate-memory-id (memory-id uint))
  (and (> memory-id u0) (< memory-id (var-get next-memory-id)))
)


(define-private (add-memory-to-recipient (recipient principal) (memory-id uint))
  (let ((current-memories (default-to (list) (get memory-ids (map-get? recipient-memories { recipient: recipient })))))
    (begin
      (map-set recipient-memories 
        { recipient: recipient }
        { memory-ids: (unwrap! (as-max-len? (append current-memories memory-id) u100) (err u999)) }
      )
      (ok true)
    )
  )
)

;; Add memory to user's created memories
(define-private (add-memory-to-user (user principal) (memory-id uint))
  (let ((current-memories (default-to (list) (get memory-ids (map-get? user-memories { user: user })))))
    (begin
      (map-set user-memories
        { user: user }
        { memory-ids: (unwrap! (as-max-len? (append current-memories memory-id) u100) (err u999)) }
      )
      (ok true)
    )
  )
)

;; Public Functions

;; Create a new memory entry
(define-public (create-memory 
  (recipient principal)
  (memory-type uint)
  (encrypted-content (string-ascii 2048))
  (encrypted-key (string-ascii 512))
  (title (string-ascii 100))
  (description (string-ascii 500))
  (release-time uint)
)
  (let ((memory-id (var-get next-memory-id)))
    ;; Added comprehensive input validation
    (asserts! (validate-string-input encrypted-content MIN_CONTENT_LENGTH MAX_CONTENT_LENGTH) ERR_EMPTY_CONTENT)
    (asserts! (validate-string-input encrypted-key MIN_KEY_LENGTH MAX_KEY_LENGTH) ERR_EMPTY_CONTENT)
    (asserts! (validate-string-input title MIN_TITLE_LENGTH MAX_TITLE_LENGTH) ERR_INVALID_INPUT)
    (asserts! (validate-string-input description MIN_DESCRIPTION_LENGTH MAX_DESCRIPTION_LENGTH) ERR_INVALID_INPUT)
    (asserts! (is-valid-memory-type memory-type) ERR_INVALID_MEMORY_TYPE)
    (asserts! (not (is-eq recipient tx-sender)) ERR_INVALID_RECIPIENT)
    (asserts! (> release-time stacks-block-height) ERR_RELEASE_TIME_NOT_REACHED)
    
    ;; Pay contract fee
    (try! (stx-transfer? (var-get contract-fee) tx-sender CONTRACT_OWNER))
    
    ;; Store memory
    (map-set memories
      { memory-id: memory-id }
      {
        creator: tx-sender,
        recipient: recipient,
        memory-type: memory-type,
        encrypted-content: encrypted-content,
        encrypted-key: encrypted-key,
        title: title,
        description: description,
        created-at: stacks-block-height,
        release-time: release-time,
        is-released: false,
        access-count: u0
      }
    )
    
    ;; Update user and recipient memory lists
    (try! (add-memory-to-user tx-sender memory-id))
    (try! (add-memory-to-recipient recipient memory-id))
    
    ;; Increment memory ID
    (var-set next-memory-id (+ memory-id u1))
    
    (ok memory-id)
  )
)

;; Release memory to recipient (can be called by creator or automatically after release-time)
(define-public (release-memory (memory-id uint))
  (let ((memory-data (unwrap! (map-get? memories { memory-id: memory-id }) ERR_MEMORY_NOT_FOUND)))
    ;; Added memory-id validation
    (asserts! (validate-memory-id memory-id) ERR_INVALID_INPUT)
    (asserts! 
      (or 
        (is-eq tx-sender (get creator memory-data))
        (>= stacks-block-height (get release-time memory-data))
      ) 
      ERR_NOT_AUTHORIZED
    )
    (asserts! (not (get is-released memory-data)) ERR_MEMORY_ALREADY_RELEASED)
    
    ;; Mark as released
    (map-set memories
      { memory-id: memory-id }
      (merge memory-data { is-released: true })
    )
    
    (ok true)
  )
)

;; Access memory (only by recipient after release)
(define-public (access-memory (memory-id uint))
  (let ((memory-data (unwrap! (map-get? memories { memory-id: memory-id }) ERR_MEMORY_NOT_FOUND)))
    ;; Added memory-id validation
    (asserts! (validate-memory-id memory-id) ERR_INVALID_INPUT)
    (asserts! (is-eq tx-sender (get recipient memory-data)) ERR_NOT_AUTHORIZED)
    (asserts! (get is-released memory-data) ERR_MEMORY_ALREADY_RELEASED)
    
    ;; Update access count
    (map-set memories
      { memory-id: memory-id }
      (merge memory-data { access-count: (+ (get access-count memory-data) u1) })
    )
    
    ;; Log access
    (map-set memory-access-log
      { memory-id: memory-id, accessor: tx-sender }
      { access-time: stacks-block-height, access-count: (+ (get access-count memory-data) u1) }
    )
    
    (ok memory-data)
  )
)

;; Update contract fee (only owner)
(define-public (update-contract-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    ;; Added fee validation to prevent excessive fees
    (asserts! (<= new-fee MAX_FEE) ERR_INVALID_FEE)
    (var-set contract-fee new-fee)
    (ok true)
  )
)

;; Emergency release (only creator)
(define-public (emergency-release (memory-id uint))
  (let ((memory-data (unwrap! (map-get? memories { memory-id: memory-id }) ERR_MEMORY_NOT_FOUND)))
    ;; Added memory-id validation
    (asserts! (validate-memory-id memory-id) ERR_INVALID_INPUT)
    (asserts! (is-eq tx-sender (get creator memory-data)) ERR_NOT_AUTHORIZED)
    
    (map-set memories
      { memory-id: memory-id }
      (merge memory-data { is-released: true, release-time: stacks-block-height
       })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get memory details (limited info for non-recipients)
(define-read-only (get-memory (memory-id uint))
  (match (map-get? memories { memory-id: memory-id })
    memory-data 
    (if (or 
          (is-eq tx-sender (get creator memory-data))
          (and (is-eq tx-sender (get recipient memory-data)) (get is-released memory-data))
        )
      (ok memory-data)
      (ok {
        creator: (get creator memory-data),
        recipient: (get recipient memory-data),
        memory-type: (get memory-type memory-data),
        title: (get title memory-data),
        description: (get description memory-data),
        created-at: (get created-at memory-data),
        release-time: (get release-time memory-data),
        is-released: (get is-released memory-data),
        encrypted-content: "",
        encrypted-key: "",
        access-count: u0
      })
    )
    ERR_MEMORY_NOT_FOUND
  )
)

;; Get user's created memories
(define-read-only (get-user-memories (user principal))
  (default-to (list) (get memory-ids (map-get? user-memories { user: user })))
)

;; Get recipient's memories
(define-read-only (get-recipient-memories (recipient principal))
  (default-to (list) (get memory-ids (map-get? recipient-memories { recipient: recipient })))
)

;; Get contract stats
(define-read-only (get-contract-stats)
  (ok {
    total-memories: (- (var-get next-memory-id) u1),
    contract-fee: (var-get contract-fee),
    contract-owner: CONTRACT_OWNER
  })
)

;; Check if memory is ready for release
(define-read-only (is-memory-ready-for-release (memory-id uint))
  (match (map-get? memories { memory-id: memory-id })
    memory-data (ok (>= stacks-block-height (get release-time memory-data)))
    ERR_MEMORY_NOT_FOUND
  )
)
