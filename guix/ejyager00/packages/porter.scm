(define-module (ejyager00 packages porter)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix gexp)
  #:use-module (guix build-system meson)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages pkg-config))

(define-public porter
  ;; The commit is written out in full, not bound in a `let': `guix refresh
  ;; -u' (git-head updater) only rewrites literals inside the package form.
  ;; It leaves the revision alone, so bump that by hand.
  (package
    (name "porter")
    (version (git-version "0.1.0" "3" "23e7e71902bc909b005f64d02876184c82f07298"))
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/ejyager00/porter")
             (commit "23e7e71902bc909b005f64d02876184c82f07298")))
       (file-name (git-file-name name version))
       (sha256
        (base32 "18q1x757hbx06bjfxxjc5c03fs38s5xif36r6klb8hb0qdzzhfch"))))
    (build-system meson-build-system)
    ;; meson's `units' test (GLib-only unit tests) runs in the check phase.
    ;; The end-to-end tests (scripts/*-tests.sh) need a headless sway and
    ;; are not run here.
    (native-inputs (list `(,glib "bin") pkg-config))
    (inputs (list glib gtk gtk4-layer-shell json-glib linux-pam))
    (properties '((git-head . "master")))
    (home-page "https://github.com/ejyager00/porter")
    (synopsis "Greetd greeter and Wayland screen locker with one look")
    (description
     "Porter is a greetd greeter and a Wayland screen locker that share one
GTK 4 interface: a background on every monitor, a clock and date, and a
translucent login card on a chosen monitor.  @command{porter greet} runs under
a layer-shell compositor such as Sway and starts the chosen Wayland session
through the user's login shell; @command{porter lock} locks the session with
the ext-session-lock protocol and checks the password with PAM.  Both offer
sleep, restart and shut down through logind.")
    (license license:gpl3+)))
