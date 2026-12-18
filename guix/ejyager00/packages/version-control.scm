;;; Ported from the panther channel (px packages version-control),
;;; Copyright © 2026 Franz Geffke <mail@gofranz.com>.

(define-module (ejyager00 packages version-control)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix build-system copy)
  #:use-module ((guix licenses) #:prefix license:))

;; Upstream's static release build; Guix has no gh (its Go dependency tree
;; is not packaged).
(define-public gh
  (package
    (name "gh")
    (version "2.107.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append "https://github.com/cli/cli/releases/download/v"
                           version "/gh_" version "_linux_amd64.tar.gz"))
       (sha256
        (base32 "0w5jpfbdgpgjj274g5pmxg0ax44lkgjs93vghg5qrkr3sghpxx9z"))))
    (build-system copy-build-system)
    (arguments
     (list
      #:install-plan #~'(("bin/gh" "bin/")
                         ("share/man" "share/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'generate-completions
            (lambda _
              (let ((gh (string-append #$output "/bin/gh")))
                (for-each
                 (lambda (shell file)
                   (let ((file (string-append #$output file)))
                     (mkdir-p (dirname file))
                     (with-output-to-file file
                       (lambda ()
                         (invoke gh "completion" "-s" shell)))))
                 '("bash" "zsh" "fish")
                 '("/share/bash-completion/completions/gh"
                   "/share/zsh/site-functions/_gh"
                   "/share/fish/vendor_completions.d/gh.fish"))))))))
    (supported-systems '("x86_64-linux"))
    (properties
     '((release-manifest
        (url . "https://api.github.com/repos/cli/cli/releases/latest")
        (field "tag_name")
        (version-regexp . "^v(.+)$"))))
    (home-page "https://cli.github.com")
    (synopsis "GitHub command-line tool")
    (description
     "gh is GitHub on the command line.  It brings pull requests, issues, and
other GitHub concepts to the terminal next to where you are already working
with git and your code.")
    (license license:expat)))
