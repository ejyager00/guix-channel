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
    (version "1.106.7")
    (source
     (origin
       (method go-fetch-vendored)
       (uri (go-git-reference
             (url "https://github.com/tailscale/tailscale")
             (commit (string-append "v" version))
             (go go-1.27)
             ;; Upstream wants 1.27.4; Guix has 1.27.3.  Drop once it doesn't.
             (go-directive "1.27.3")
             (sha (base32 "0m4ybcgmmkkpjgkfx7vij11hn26w7s26h66hpc7dkjp1zs84zwfi"))))
       ;; Versioned, so a bump with a stale sha256 fails with a hash
       ;; mismatch instead of silently reusing the old vendored tarball.
       (file-name (string-append "tailscale-" version))
       (sha256
        (base32 "0xifljcn8zxdrdai63n6123nv7rz5nlfrdrvpilfv4ay26dahfpw"))))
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
