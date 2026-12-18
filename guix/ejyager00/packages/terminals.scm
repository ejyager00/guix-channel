;;; Ported from the panther channel (px packages terminals),
;;; Copyright © 2026 Franz Geffke <mail@gofranz.com>.

(define-module (ejyager00 packages terminals)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (nonguix build-system binary)
  #:use-module (gnu packages fontutils)
  #:use-module (gnu packages freedesktop)
  #:use-module (gnu packages gcc)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages glib)
  #:use-module (gnu packages gnome)
  #:use-module (gnu packages gtk)
  #:use-module (gnu packages regex)
  #:use-module (gnu packages xorg))

;; Repackages the unofficial Debian build: building Ghostty from source needs
;; a Zig package cache Guix can't populate offline.  The .deb revision is
;; folded into the version (1.4.0+2 upstream -> 1.4.0-2).
(define-public ghostty
  (package
    (name "ghostty")
    (version "1.4.0-2")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/dariogriffo/ghostty-debian/releases/download/"
             "1.4.0%2B2/ghostty_1.4.0-2.trixie_amd64.deb"))
       (file-name (string-append name "-" version ".deb"))
       (sha256
        (base32 "081wy2lsfbk0mivkxrgxwyxicwi7sskw8dw2w5dp4vwk5hvralb7"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:validate-runpath? #f
      #:patchelf-plan
      #~'(("usr/bin/ghostty"
           ("gtk" "glib" "libadwaita" "gtk4-layer-shell" "wayland" "libx11"
            "fontconfig" "freetype" "harfbuzz" "oniguruma" "gcc:lib" "mesa")))
      #:install-plan
      #~(cons '("usr/bin" "bin")
              (map (lambda (dir)
                     (list (string-append "usr/share/" dir)
                           (string-append "share/" dir)))
                   '("applications" "bash-completion" "fish" "zsh" "icons"
                     "locale" "man" "metainfo" "terminfo" "nvim" "vim" "bat"
                     "kio" "dbus-1" "systemd" "nautilus-python" "ghostty")))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'fix-desktop-file
            (lambda _
              (substitute* (string-append
                            #$output "/share/applications/"
                            "com.mitchellh.ghostty.desktop")
                (("/usr/bin/ghostty")
                 (string-append #$output "/bin/ghostty"))))))))
    (inputs
     `(("fontconfig" ,fontconfig)
       ("freetype" ,freetype)
       ("gcc:lib" ,gcc "lib")
       ("glib" ,glib)
       ("gtk" ,gtk)
       ("gtk4-layer-shell" ,gtk4-layer-shell)
       ("harfbuzz" ,harfbuzz)
       ("libadwaita" ,libadwaita)
       ("libx11" ,libx11)
       ("mesa" ,mesa)
       ("oniguruma" ,oniguruma)
       ("wayland" ,wayland)))
    (supported-systems '("x86_64-linux"))
    (home-page "https://ghostty.org/")
    (synopsis "Fast, feature-rich, native terminal emulator")
    (description
     "Ghostty is a terminal emulator that differentiates itself by being fast,
feature-rich, and native.  It uses platform-native UI and GPU acceleration.
This package repackages the unofficial Debian binary build maintained at
@url{https://github.com/dariogriffo/ghostty-debian}.")
    (license license:expat)))
