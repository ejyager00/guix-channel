(define-module (ejyager00 packages claude)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix gexp)
  #:use-module (guix download)
  #:use-module (guix build-system pyproject)
  #:use-module (nonguix build-system binary)
  #:use-module ((nonguix licenses) #:prefix nonfree:)
  #:use-module (gnu packages bash)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages check)
  #:use-module (gnu packages nss)
  #:use-module (gnu packages python-build)
  #:use-module (gnu packages python-crypto)
  #:use-module (gnu packages python-web)
  #:use-module (gnu packages python-xyz))

(define-public ccburn
  (package
    (name "ccburn")
    (version "0.9.0")
    (source
     ;; The PyPI sdist omits tests/conftest.py, so fetch the tag.
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/JuanjoFuchs/ccburn")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0anynvyzpjj02id7z4pclcsm0sppp9lg0ayq71kgk0xycwcql1wq"))))
    (build-system pyproject-build-system)
    (arguments
     (list
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'drop-typer-all-extra
            ;; Newer typer dropped the "all" extra (rich is a hard
            ;; dependency now), so sanity-check rejects typer[all].
            (lambda _
              (substitute* "pyproject.toml"
                (("typer\\[all\\]") "typer"))))
          (add-before 'check 'set-home
            ;; The JSON output tests write state under ~/.ccburn.
            (lambda _
              (setenv "HOME" "/tmp"))))))
    ;; The app builds its TLS context from certifi at startup, so the JSON
    ;; output tests need a CA bundle even though they make no requests.
    (native-inputs (list nss-certs-for-test python-pytest python-setuptools))
    ;; ccburn calls plotext's clear_figure/clear_data/clear_color, which
    ;; plotext 6 removed; Guix's python-plotext is 5.x.
    (propagated-inputs
     (list python-certifi python-httpx python-plotext python-rich
           python-typer))
    (home-page "https://github.com/JuanjoFuchs/ccburn")
    (synopsis "Terminal burn-up charts for Claude Code usage limits")
    (description
     "ccburn shows how much of the Claude Code session and weekly usage
limits has been used, as a live terminal burn-up chart, a one-line summary for
status bars, or JSON.  It reads the OAuth credentials Claude Code stores in
@file{~/.claude/.credentials.json} and queries Anthropic's usage endpoint.")
    (license license:expat)))

;; Ported from the panther channel (px packages ai), by Franz Geffke.
(define-public claude-code
  (package
    (name "claude-code")
    (version "2.1.348")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/anthropics/claude-code/releases/download/v"
             version "/claude-linux-x64.tar.gz"))
       (file-name (string-append name "-" version "-linux-x64.tar.gz"))
       (sha256
        (base32 "0bdlrwgrq1b71z6qqg4cm1m0295fkwjsfccqi6pyhmynlbclzbfb"))))
    (build-system binary-build-system)
    (arguments
     (list
      ;; A Bun single-file executable: the JS bundle is appended to the ELF,
      ;; so stripping it would cut the program off.
      #:strip-binaries? #f
      #:validate-runpath? #f
      #:patchelf-plan #~'(("claude" ()))
      #:install-plan #~'(("claude" "bin/claude-unwrapped"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'create-wrapper
            (lambda* (#:key inputs #:allow-other-keys)
              (let ((wrapper (string-append #$output "/bin/claude")))
                (call-with-output-file wrapper
                  (lambda (port)
                    (format port "#!~a
export DISABLE_AUTOUPDATER=1
export DISABLE_INSTALLATION_CHECKS=1
exec ~a \"$@\"
"
                            (search-input-file inputs "bin/bash")
                            (string-append #$output "/bin/claude-unwrapped"))))
                (chmod wrapper #o755)))))))
    (inputs (list bash-minimal))
    (supported-systems '("x86_64-linux"))
    (properties
     '((release-manifest
        (url . "https://api.github.com/repos/anthropics/claude-code/releases/latest")
        (field "tag_name")
        (version-regexp . "^v(.+)$"))))
    (home-page "https://github.com/anthropics/claude-code")
    (synopsis "Claude AI assistant for the terminal")
    (description
     "Claude Code is an agentic coding tool that lives in your terminal.
It can understand your codebase, edit files, run terminal commands, and
handle entire workflows.  This package disables auto-updates.")
    (license
     (nonfree:nonfree "https://code.claude.com/docs/en/legal-and-compliance"))))
