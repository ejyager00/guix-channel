(define-module (ejyager00 packages agents)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module ((nonguix licenses) #:prefix nonfree:)
  #:use-module (nonguix build-system binary))

;; Both upstream binaries are statically linked (no ELF interpreter), so
;; there is nothing to patchelf: install the file and make it executable.
;; The source is a bare executable, which the unpack phase copies in under
;; the origin's file-name.

(define-public muse-code
  (package
    (name "muse-code")
    (version "1.4.28-R10562.1")
    (source
     ;; Version and checksum come from the release manifest that the channel
     ;; document https://api.meta.ai/muse-code/channels/muse-stable points to.
     ;; Old versions may vanish from lookaside, so bump when a fetch fails.
     (origin
       (method url-fetch)
       (uri (string-append
             "https://lookaside.facebook.com/lookaside/muse/download/"
             "?channel=muse&version=" version "&file=muse-x86-linux"))
       (file-name "muse")
       (sha256
        (base32 "00j27lqcvvy1mrysy2a60jf0h6wr69b1dlbakgfw6a1r9ds80w4q"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:validate-runpath? #f
      #:install-plan #~'(("muse" "bin/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'make-executable
            (lambda _
              (chmod (string-append #$output "/bin/muse") #o555))))))
    (supported-systems '("x86_64-linux"))
    (home-page "https://dev.meta.ai")
    (synopsis "AI coding agent from Meta")
    (description
     "Muse Code is a terminal coding agent from Meta, powered by its Muse
models.  This package repackages the upstream static binary directly,
bypassing the self-updating launcher that the official installer sets up.")
    (license (nonfree:nonfree "https://dev.meta.ai"))))

(define-public antigravity-cli
  (package
    (name "antigravity-cli")
    (version "1.5.30-6546581994995712")
    (source
     ;; Version comes from the installer's manifest at
     ;; https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_amd64_musl.json
     ;; The musl build is static; the glibc one would need patchelf.
     (origin
       (method url-fetch)
       (uri (string-append
             "https://storage.googleapis.com/antigravity-public/antigravity-cli/"
             version "/linux-x64-musl/cli_linux_x64_musl.tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0y3mqsmxrsgp8q9i589p9nrq1w6pwfsijcxf2s9p9834saf1magc"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:validate-runpath? #f
      ;; Upstream's installer names the command agy.
      #:install-plan #~'(("antigravity" "bin/agy"))))
    (supported-systems '("x86_64-linux"))
    (home-page "https://antigravity.google/product/antigravity-cli")
    (synopsis "Terminal coding agent from Google")
    (description
     "Antigravity CLI (@command{agy}) is the terminal interface to Google's
Antigravity agent platform, succeeding Gemini CLI.  This package repackages
the upstream static binary, bypassing the installer's self-updater.")
    (license (nonfree:nonfree "https://antigravity.google"))))

(define-public herdr
  (package
    (name "herdr")
    (version "0.9.5")
    (source
     (origin
       (method url-fetch)
       (uri (string-append "https://github.com/ogulcancelik/herdr/releases/download/v"
                           version "/herdr-linux-x86_64"))
       (file-name "herdr")
       (sha256
        (base32 "17cjb6gxh2wna8vv4bil82dz0qflfrpjcckwswc037jaifyfin8l"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:validate-runpath? #f
      #:install-plan #~'(("herdr" "bin/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'make-executable
            (lambda _
              (chmod (string-append #$output "/bin/herdr") #o555))))))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/ogulcancelik/herdr")
    (synopsis "Terminal multiplexer for running several coding agents")
    (description
     "herdr is a tmux-like terminal workspace manager for running AI coding
agents side by side.  It tracks whether each agent is idle, working or waiting
for input, keeps sessions alive in a background server, and exposes a socket
API that agents can use to drive it.  This package repackages the upstream
prebuilt static binary.")
    (license license:asl2.0)))
