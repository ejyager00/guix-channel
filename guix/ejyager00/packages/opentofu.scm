(define-module (ejyager00 packages opentofu)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix build-system go)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages golang)
  #:use-module (ejyager00 go-vendored))

;; Built against a `go mod vendor' tarball, like tailscale: the cloud SDKs
;; behind the state backends are far from packaged in Guix.  To bump, change
;; the version, then refresh both hashes (sha is the git checkout, sha256 the
;; vendored tarball).
(define-public opentofu
  (package
    (name "opentofu")
    (version "1.13.14")
    (source
     (origin
       (method go-fetch-vendored)
       (uri (go-git-reference
             (url "https://github.com/opentofu/opentofu")
             (commit (string-append "v" version))
             (go go-1.27)
             ;; Upstream wants 1.27.5; Guix has 1.27.3.  Drop once it doesn't.
             (go-directive "1.27.3")
             (sha (base32 "03ccpy7ciq4pvpy5fmwd49cnn8dk15g61s8hw877vy1n6glkp50w"))))
       ;; Versioned, so a bump with a stale sha256 fails with a hash
       ;; mismatch instead of silently reusing the old vendored tarball.
       (file-name (string-append "opentofu-" version))
       (sha256
        (base32 "0ff8ja01lkfp0ic525zqnnahjnjhmdjl1kfp1kiw2gm93iwpfim9"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/opentofu/opentofu/cmd/tofu"
      #:unpack-path "github.com/opentofu/opentofu"
      #:install-source? #f
      #:tests? #f
      ;; Otherwise the version is reported as "x.y.z-dev".
      #:build-flags
      #~(list "-ldflags=-X github.com/opentofu/opentofu/version.dev=no")
      #:go go-1.27))
    (home-page "https://opentofu.org")
    (synopsis "Declarative infrastructure-as-code tool")
    (description
     "OpenTofu is a tool for building, changing, and versioning infrastructure
declaratively.  It is a community-driven fork of Terraform, and manages
resources through provider plugins, which @command{tofu init} downloads.")
    (license license:mpl2.0)))
