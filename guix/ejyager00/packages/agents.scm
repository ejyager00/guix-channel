(define-module (ejyager00 packages agents)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages virtualization)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module ((nonguix licenses) #:prefix nonfree:)
  #:use-module (nonguix build-system binary))

;; The upstream binary is statically linked (no ELF interpreter), so there is
;; nothing to patchelf: install the file and make it executable.  The source
;; is a bare executable, which the unpack phase copies in under the origin's
;; file-name.

(define-public muse-code
  (package
    (name "muse-code")
    (version "1.5.5-R11585.1")
    (source
     ;; Version and checksum come from the release manifest that the channel
     ;; document https://api.meta.ai/muse-code/channels/muse-stable points to.
     ;; Old versions may vanish from lookaside, so bump when a fetch fails.
     (origin
       (method url-fetch)
       (uri (string-append
             "https://lookaside.facebook.com/lookaside/muse/download/"
             "?channel=muse&version=" version "&file=muse-x86-linux"))
       (file-name (string-append name "-" version))
       (sha256
        (base32 "1bq9wk6qadj428ixmk64nn1fdxal39is43lc213ihap2lcf22d6d"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:validate-runpath? #f
      #:install-plan #~'((#$(string-append name "-" version) "bin/muse"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'make-executable
            (lambda _
              (chmod (string-append #$output "/bin/muse") #o555))))))
    (supported-systems '("x86_64-linux"))
    (properties
     '((release-manifest
        (url . "https://api.meta.ai/muse-code/channels/muse-stable")
        (field "version"))))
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
    (version "1.6.4-4620199824064512")
    (source
     ;; Version comes from the installer's manifest at
     ;; https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_amd64.json
     ;; Upstream dropped the static musl build after 1.6.1; this one is
     ;; dynamically linked, but only against glibc.
     (origin
       (method url-fetch)
       (uri (string-append
             "https://storage.googleapis.com/antigravity-public/antigravity-cli/"
             version "/linux-x64/cli_linux_x64.tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "1w3z876kcdhhb84ap6zf6f9az97qmv13242a8yzm16nqzf84q0v7"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      ;; It lists ld-linux-x86-64.so.2 as NEEDED, which the validator rejects
      ;; although the interpreter already satisfies it.
      #:validate-runpath? #f
      #:patchelf-plan #~'(("antigravity" ()))
      ;; Upstream's installer names the command agy.
      #:install-plan #~'(("antigravity" "bin/agy"))))
    (supported-systems '("x86_64-linux"))
    (properties
     ;; The manifest's "version" omits the build id; its URL has both.
     '((release-manifest
        (url . "https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_amd64.json")
        (field "url")
        (version-regexp . "/antigravity-cli/([^/]+)/"))))
    (home-page "https://antigravity.google/product/antigravity-cli")
    (synopsis "Terminal coding agent from Google")
    (description
     "Antigravity CLI (@command{agy}) is the terminal interface to Google's
Antigravity agent platform, succeeding Gemini CLI.  This package repackages
the upstream prebuilt binary, bypassing the installer's self-updater.")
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
       (file-name (string-append name "-" version))
       (sha256
        (base32 "17cjb6gxh2wna8vv4bil82dz0qflfrpjcckwswc037jaifyfin8l"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:validate-runpath? #f
      #:install-plan #~'((#$(string-append name "-" version) "bin/herdr"))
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

(define-public t3code
  (package
    (name "t3code")
    (version "0.1.18")
    (source
     ;; The headless server/CLI build, not the Electron .deb/AppImage: it
     ;; serves the web client for use in an ordinary browser.
     (origin
       (method url-fetch)
       (uri (string-append "https://github.com/pingdotgg/t3code/releases/download/v"
                           version "/t3-" version "-linux-x64.tar.gz"))
       (sha256
        (base32 "1ckmgywyl09hvnszs7lyslkfylbzvfcjyhyvc5hrlcfr3z51gqgh"))))
    (build-system binary-build-system)
    (arguments
     (list
      ;; t3 is a Node single-executable application: stripping would drop
      ;; the .note.node.sea payload.  The bundled node_modules carry many
      ;; prebuilt addons (including musl and arm64 ones) that are dlopened
      ;; into the already-patched process, so don't validate their RUNPATHs.
      #:strip-binaries? #f
      #:validate-runpath? #f
      #:patchelf-plan
      #~`(("t3" ("gcc" ("out" "/share/t3code/lib")))
          ("resource-monitor/linux-x64/t3-resource-monitor"))
      #:install-plan #~'(("." "share/t3code/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'symlink-binary
            (lambda _
              ;; t3 finds client/ and node_modules/ next to its real path
              ;; (/proc/self/exe), so a plain symlink is enough.
              (mkdir-p (string-append #$output "/bin"))
              (symlink (string-append #$output "/share/t3code/t3")
                       (string-append #$output "/bin/t3")))))))
    (inputs (list `(,gcc "lib")))
    (supported-systems '("x86_64-linux"))
    (properties
     '((release-manifest
        (url . "https://api.github.com/repos/pingdotgg/t3code/releases/latest")
        (field "tag_name")
        (version-regexp . "^v(.+)$"))))
    (home-page "https://t3.codes")
    (synopsis "Web GUI for coding agents")
    (description
     "T3 Code is a front end for coding agents such as Codex and Claude Code
that works with existing agent subscriptions, shows reviewable diffs, and runs
commands in your projects.  This package provides the @command{t3} server and
CLI, which serves the web interface for use in a browser; it does not include
the Electron desktop app.  It repackages the upstream prebuilt release.")
    ;; T3 Code itself is MIT; the bundled prebuilt node_modules carry their
    ;; own licenses.
    (license license:expat)))

(define-public codex
  (package
    (name "codex")
    (version "0.180.0")
    (source
     ;; The full "package" layout, not the bare codex-<target> binary: the
     ;; background app-server daemon (what lets several TUI sessions share
     ;; one server) copies its install from the directory holding
     ;; codex-package.json next to the canonical bin/codex, and refuses to
     ;; start without one.  Everything is static musl except the optional
     ;; voice host, which is glibc-linked and left untouched (unused).
     (origin
       (method url-fetch)
       (uri (string-append "https://github.com/openai/codex/releases/download/rust-v"
                           version "/codex-package-x86_64-unknown-linux-musl.tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "1chcnw8dqcxgpaknnpd2mncx925x1wsxgfv7wwc5lzdbjb1vrf1c"))))
    (build-system binary-build-system)
    (arguments
     (list
      ;; The daemon hashes the package tree and checks the bundled bwrap's
      ;; digest, so the files must stay byte-for-byte as shipped.
      #:strip-binaries? #f
      #:validate-runpath? #f
      #:install-plan #~'(("." "libexec/codex/"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            ;; The tarball has several top-level entries; the stock unpack
            ;; would descend into the first directory (bin/).
            (lambda* (#:key source #:allow-other-keys)
              (mkdir "codex")
              (invoke "tar" "-xzf" source "-C" "codex")
              (chdir "codex")))
          ;; Only the unused glibc voice libs would land in it, and it would
          ;; collide in the profile.
          (delete 'make-dynamic-linker-cache)
          (add-after 'install 'symlink-binary
            (lambda _
              ;; Codex locates its package from /proc/self/exe, so a
              ;; symlink keeps the layout out of the profile root.
              (mkdir-p (string-append #$output "/bin"))
              (symlink (string-append #$output "/libexec/codex/bin/codex")
                       (string-append #$output "/bin/codex")))))))
    ;; Codex warns on every start unless bwrap is on PATH; it then prefers
    ;; the system one over codex-resources/bwrap.
    (propagated-inputs (list bubblewrap))
    (supported-systems '("x86_64-linux"))
    (properties
     '((release-manifest
        (url . "https://api.github.com/repos/openai/codex/releases/latest")
        (field "tag_name")
        (version-regexp . "^rust-v(.+)$"))))
    (home-page "https://github.com/openai/codex")
    (synopsis "AI coding agent from OpenAI")
    (description
     "Codex CLI is a terminal coding agent from OpenAI.  This package
repackages the upstream prebuilt static release in its complete package
layout (with @command{codex-exec-server}, @command{codex-code-mode-host}, a
bundled @command{rg} and @command{bwrap}), which the shared background
app-server daemon requires.")
    (license license:asl2.0)))
