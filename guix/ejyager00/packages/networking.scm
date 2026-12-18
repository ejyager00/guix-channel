;;; Tailscale ported from the panther channel (px packages networking),
;;; Copyright © 2026 Franz Geffke <mail@gofranz.com>; derived in turn from
;;; guix-tailscale by Brennan Vincent, https://github.com/umanwizard/guix-tailscale
;;; (Apache License 2.0).

(define-module (ejyager00 packages networking)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix utils)
  #:use-module (guix build-system go)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages golang)
  #:use-module (ejyager00 go-vendored))

;; Built against a `go mod vendor' tarball rather than packaged Go inputs:
;; Tailscale's dependency tree is far from packaged in Guix.  `guix refresh'
;; can't follow this origin; to bump, change the version, then refresh both
;; hashes (sha is the git checkout, sha256 the vendored tarball).
(define-public tailscale
  (package
    (name "tailscale")
    (version "1.104.5")
    (source
     (origin
       (method go-fetch-vendored)
       (uri (go-git-reference
             (url "https://github.com/tailscale/tailscale")
             (commit (string-append "v" version))
             (go go-1.27)
             (sha (base32 "0wwr54km7hri7aa67rickjqlp47yv8h93ds61i2x9h7rxq2jkbka"))))
       (sha256
        (base32 "19w2fnygfx171wlyccg18z1dfqgmzm6sb0h6x3dwyzd1n8vi7z9j"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "tailscale.com/cmd/tailscale"
      #:unpack-path "tailscale.com"
      #:install-source? #f
      #:tests? #f
      #:go go-1.27))
    (home-page "https://tailscale.com")
    (synopsis "Tailscale VPN client")
    (description "Tailscale is a zero-config VPN based on WireGuard.
This package provides the Tailscale client command-line interface.")
    (license license:bsd-3)))

(define-public tailscaled
  (let ((import-path "tailscale.com/cmd/tailscaled"))
    (package
      (inherit tailscale)
      (name "tailscaled")
      (arguments
       (substitute-keyword-arguments (package-arguments tailscale)
         ((#:import-path _ #f) import-path)
         ((#:phases phases #~%standard-phases)
          #~(modify-phases #$phases
              (replace 'build
                (lambda _
                  (unsetenv "GO111MODULE")
                  (with-directory-excursion "src/tailscale.com"
                    (invoke "go" "build" "-o" "tailscaled" #$import-path))))
              (replace 'install
                (lambda _
                  (install-file "src/tailscale.com/tailscaled"
                                (string-append #$output "/bin"))))))))
      (synopsis "Tailscale VPN daemon")
      (description "Tailscale is a zero-config VPN based on WireGuard.
This package provides the Tailscale daemon (tailscaled) which manages
the VPN connection."))))
