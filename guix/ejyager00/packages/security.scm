;;; keychain ported from the panther channel (px packages password-utils),
;;; Copyright © 2026 Franz Geffke <mail@gofranz.com>.

(define-module (ejyager00 packages security)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix gexp)
  #:use-module (guix build-system pyproject)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages check)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages python-build))

;; Keychain 3 is a Python rewrite; Guix still has the 2.9 shell script.
(define-public keychain
  (package
    (name "keychain")
    (version "3.0.11")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/danielrobbins/keychain")
             (commit version)))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0hm0mwq1zphpq0bkacnkfkimibc6z8bgx2yhywy8j0jqp5j121dc"))))
    (build-system pyproject-build-system)
    (arguments
     (list
      ;; The e2e suites drive real agents, which the build sandbox can't host.
      #:test-flags
      #~(list "--ignore-glob=tests/*e2e*.py"
              "--ignore=tests/test_distributions.py")
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'install-man-page
            (lambda _
              (invoke "make" "install-man" "PYTHON=python3"
                      (string-append "PREFIX=" #$output)))))))
    (native-inputs
     (list python-pytest python-setuptools python-wheel))
    (propagated-inputs (list procps))
    (home-page "https://github.com/danielrobbins/keychain")
    (synopsis "Manager for ssh-agent and gpg-agent with key caching")
    (description
     "Keychain starts @command{ssh-agent} and @command{gpg-agent} once per
system and lets shells and scripts reuse them, so private keys only need to be
unlocked once per login.  It is usually run from shell profiles like
@file{~/.bash_profile}, but also works with non-interactive shells.")
    (license license:gpl3)))
