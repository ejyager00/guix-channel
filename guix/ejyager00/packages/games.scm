(define-module (ejyager00 packages games)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix gexp)
  #:use-module (guix utils)
  #:use-module (guix build-system gnu)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages pkg-config))

(define-public hoi4-game-tracker
  ;; The commit is written out in full, not bound in a `let': `guix refresh
  ;; -u' (git-head updater) only rewrites literals inside the package form.
  ;; It leaves the revision alone, so bump that by hand.
  (package
    (name "hoi4-game-tracker")
    (version (git-version "0.3.0" "1" "ec42157b063f7cb39a5a4436bc55fc916e18e20d"))
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://git.yager.me/eric/hoi4-game-tracker")
             (commit "ec42157b063f7cb39a5a4436bc55fc916e18e20d")))
       (file-name (git-file-name name version))
       (sha256
        (base32 "06yddhvaj9b89gdyz833b52i05c65vw0sjzzs7z084hqkia9g720"))))
    (build-system gnu-build-system)
    (arguments
     (list
      #:make-flags #~(list (string-append "CC=" #$(cc-for-target))
                           (string-append "PREFIX=" #$output))
      #:test-target "test"
      #:phases
      #~(modify-phases %standard-phases
          (delete 'configure)
          (add-before 'check 'set-home
            (lambda _
              (setenv "HOME" (getcwd))))
          (add-after 'install 'fix-desktop-file
            (lambda _
              (substitute* (string-append
                            #$output "/share/applications/"
                            "org.hoi4.GameTracker.desktop")
                (("^Exec=env GSK_RENDERER=cairo hoi4-game-tracker")
                 (string-append "Exec=" (which "env")
                                " GSK_RENDERER=cairo "
                                #$output "/bin/hoi4-game-tracker"))))))))
    ;; dbus: the tests run a private bus with a mock screen sharing portal.
    (native-inputs (list dbus pkg-config))
    ;; xz: gtk4.pc needs liblzma.pc (via libtiff), which gtk does not propagate.
    (inputs (list gtk pipewire xz))
    (properties '((git-head . "master")))
    (home-page "https://git.yager.me/eric/hoi4-game-tracker")
    (synopsis "Second-monitor run tracker for Hearts of Iron IV nation guides")
    (description
     "HOI4 Game Tracker is a lightweight GTK 4 companion application that turns
Markdown nation guides into a pre-unpause checklist with rendered MIO upgrade
trees, an active-play dashboard (national focus, multi-slot research, spy
agency, political/command power, army/navy/air XP, faction goals, construction
milestones and event lookups) and phased mid/late-game notes.  When a local
Hearts of Iron IV installation is present, icons and MIO trees are loaded
directly from it on demand.")
    (license license:gpl3+)))
