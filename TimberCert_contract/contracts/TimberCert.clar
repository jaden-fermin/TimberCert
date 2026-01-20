;; title: TimberCert
;; version: 1.0.0
;; summary: NFT certificates for timber batches with origin and sustainability verification
;; description: Mints certificates (NFTs) for timber batches, providing on-chain verification
;;              of origin and sustainable forestry practices.

;; traits
;;

;; token definitions
(define-non-fungible-token timber-certificate uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-BATCH (err u103))
(define-constant ERR-NOT-OWNER (err u104))
(define-constant ERR-ALREADY-REVOKED (err u105))
(define-constant ERR-NOT-CERTIFIER (err u106))

;; data vars
(define-data-var certificate-counter uint u0)

;; data maps

;; Map to store timber batch certificate metadata
(define-map timber-batches
    uint
    {
        batch-id: (string-ascii 64),
        origin-location: (string-ascii 128),
        species: (string-ascii 64),
        volume-cubic-meters: uint,
        harvest-date: uint,
        certifier: principal,
        owner: principal,
        is-sustainable: bool,
        certification-standard: (string-ascii 64),
        is-revoked: bool,
        created-at: uint
    }
)

;; Map to track authorized certifiers
(define-map authorized-certifiers principal bool)

;; Map to track batch-id to certificate-id for lookups
(define-map batch-to-certificate (string-ascii 64) uint)

;; public functions

;; Add an authorized certifier (only contract owner)
(define-public (add-certifier (certifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-certifiers certifier true))
    )
)

;; Remove an authorized certifier (only contract owner)
(define-public (remove-certifier (certifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-delete authorized-certifiers certifier))
    )
)

;; Mint a new timber certificate (only authorized certifiers)
(define-public (mint-certificate
    (batch-id (string-ascii 64))
    (origin-location (string-ascii 128))
    (species (string-ascii 64))
    (volume-cubic-meters uint)
    (harvest-date uint)
    (recipient principal)
    (is-sustainable bool)
    (certification-standard (string-ascii 64)))
    (let
        (
            (certificate-id (+ (var-get certificate-counter) u1))
        )
        ;; Check if sender is an authorized certifier
        (asserts! (is-authorized-certifier tx-sender) ERR-NOT-CERTIFIER)
        ;; Check if batch-id already exists
        (asserts! (is-none (map-get? batch-to-certificate batch-id)) ERR-ALREADY-EXISTS)
        ;; Check valid volume
        (asserts! (> volume-cubic-meters u0) ERR-INVALID-BATCH)

        ;; Mint the NFT
        (try! (nft-mint? timber-certificate certificate-id recipient))

        ;; Store the batch metadata
        (map-set timber-batches certificate-id {
            batch-id: batch-id,
            origin-location: origin-location,
            species: species,
            volume-cubic-meters: volume-cubic-meters,
            harvest-date: harvest-date,
            certifier: tx-sender,
            owner: recipient,
            is-sustainable: is-sustainable,
            certification-standard: certification-standard,
            is-revoked: false,
            created-at: stacks-block-height
        })

        ;; Map batch-id to certificate-id
        (map-set batch-to-certificate batch-id certificate-id)

        ;; Increment counter
        (var-set certificate-counter certificate-id)

        (ok certificate-id)
    )
)

;; Transfer a certificate to a new owner
(define-public (transfer-certificate (certificate-id uint) (new-owner principal))
    (let
        (
            (batch-data (unwrap! (map-get? timber-batches certificate-id) ERR-NOT-FOUND))
            (current-owner (get owner batch-data))
        )
        ;; Check if sender is the current owner
        (asserts! (is-eq tx-sender current-owner) ERR-NOT-OWNER)
        ;; Check if certificate is not revoked
        (asserts! (not (get is-revoked batch-data)) ERR-ALREADY-REVOKED)

        ;; Transfer the NFT
        (try! (nft-transfer? timber-certificate certificate-id tx-sender new-owner))

        ;; Update the owner in metadata
        (map-set timber-batches certificate-id (merge batch-data { owner: new-owner }))

        (ok true)
    )
)

;; Revoke a certificate (only the original certifier or contract owner)
(define-public (revoke-certificate (certificate-id uint))
    (let
        (
            (batch-data (unwrap! (map-get? timber-batches certificate-id) ERR-NOT-FOUND))
        )
        ;; Check if sender is the certifier or contract owner
        (asserts! (or
            (is-eq tx-sender (get certifier batch-data))
            (is-eq tx-sender CONTRACT-OWNER)
        ) ERR-NOT-AUTHORIZED)
        ;; Check if not already revoked
        (asserts! (not (get is-revoked batch-data)) ERR-ALREADY-REVOKED)

        ;; Mark as revoked
        (map-set timber-batches certificate-id (merge batch-data { is-revoked: true }))

        (ok true)
    )
)

;; read only functions

;; Check if a principal is an authorized certifier
(define-read-only (is-authorized-certifier (certifier principal))
    (or
        (is-eq certifier CONTRACT-OWNER)
        (default-to false (map-get? authorized-certifiers certifier))
    )
)

;; Get certificate details by certificate ID
(define-read-only (get-certificate (certificate-id uint))
    (map-get? timber-batches certificate-id)
)

;; Get certificate ID by batch ID
(define-read-only (get-certificate-by-batch-id (batch-id (string-ascii 64)))
    (map-get? batch-to-certificate batch-id)
)

;; Get the owner of a certificate
(define-read-only (get-certificate-owner (certificate-id uint))
    (nft-get-owner? timber-certificate certificate-id)
)

;; Check if a certificate is valid (exists and not revoked)
(define-read-only (is-certificate-valid (certificate-id uint))
    (match (map-get? timber-batches certificate-id)
        batch-data (not (get is-revoked batch-data))
        false
    )
)

;; Verify sustainability status of a certificate
(define-read-only (is-sustainable-timber (certificate-id uint))
    (match (map-get? timber-batches certificate-id)
        batch-data (and
            (not (get is-revoked batch-data))
            (get is-sustainable batch-data)
        )
        false
    )
)

;; Get total number of certificates minted
(define-read-only (get-total-certificates)
    (var-get certificate-counter)
)

;; Get the certifier of a specific certificate
(define-read-only (get-certifier (certificate-id uint))
    (match (map-get? timber-batches certificate-id)
        batch-data (some (get certifier batch-data))
        none
    )
)

;; Get the certification standard of a certificate
(define-read-only (get-certification-standard (certificate-id uint))
    (match (map-get? timber-batches certificate-id)
        batch-data (some (get certification-standard batch-data))
        none
    )
)

;; private functions
;;
