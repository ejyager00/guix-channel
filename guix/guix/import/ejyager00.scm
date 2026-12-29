;;; Updaters for packages in the ejyager00 channel whose upstreams the stock
;;; Guix updaters cannot follow.  `guix refresh' discovers any
;;; <upstream-updater> exported from a (guix import ...) module of a pulled
;;; channel, so these apply once the channel is in `guix describe'.
;;;
;;; The updaters are opt-in through package properties:
;;;
;;;   (release-manifest
;;;    (url . "https://…")              ;JSON document to fetch
;;;    (field "key" …)                  ;path to the version string in it
;;;    (version-regexp . "^v(.+)$"))    ;optional: version is group 1
;;;
;;; The new download URL is the current one with every occurrence of the old
;;; version replaced by the new one, as `guix refresh -u' does for the
;;; version literal in the package definition.
;;;
;;;   (git-head . "master")             ;track the tip of this branch
;;;
;;; for git-fetch packages pinned with `git-version'.  `guix refresh -u'
;;; rewrites the commit and hash but not the revision passed to `git-version':
;;; bump that by hand.
;;;
;;;   (dependent-go-mod . "charm.land/glow/v3")
;;;
;;; for Go modules packaged only for the sake of another one: follow the
;;; version required by the go.mod of that module's latest release, rather
;;; than the module's own releases.
;;;
;;; Guix tries updaters in alphabetical order, so names must sort before
;;; "github" to take precedence over it.

(define-module (guix import ejyager00)
  #:use-module (git)
  #:use-module (guix git-download)
  #:use-module (guix http-client)
  #:use-module (guix import json)
  #:use-module (guix memoization)
  #:use-module (guix packages)
  #:use-module (guix upstream)
  #:use-module ((guix utils) #:select (string-replace-substring))
  #:use-module (ice-9 match)
  #:use-module (ice-9 regex)
  #:use-module (ice-9 textual-ports)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-2)
  #:use-module (srfi srfi-26)
  #:export (%release-manifest-updater
            %git-head-updater
            %dependent-go-mod-updater))


;;;
;;; release-manifest
;;;

(define (manifest-spec package)
  (assq-ref (package-properties package) 'release-manifest))

(define (manifest-package? package)
  (and (manifest-spec package)
       (origin? (package-source package))
       (string? (origin-uri (package-source package)))))

(define (json-ref json path)
  (fold (lambda (key obj)
          (and obj
               (if (and (pair? obj) (string? key))
                   (assoc-ref obj key)
                   #f)))
        json
        path))

(define (fetch-manifest url)
  (json-fetch url
              #:headers
              `((user-agent . "GNU Guile")
                (Accept . "application/json")
                ,@(match (and (string-contains url "//api.github.com/")
                              (getenv "GUIX_GITHUB_TOKEN"))
                    ((? string? token)
                     `((Authorization . ,(string-append "token " token))))
                    (_ '())))))

(define* (import-manifest-release package #:key version partial-version?)
  ;; The manifests describe only the latest release.
  (and (not version)
       (let* ((spec    (manifest-spec package))
              (url     (assq-ref spec 'url))
              (path    (or (assq-ref spec 'field) '("version")))
              (regexp  (assq-ref spec 'version-regexp))
              (value   (and=> (fetch-manifest url) (lambda (j) (json-ref j path))))
              (new     (and (string? value)
                            (if regexp
                                (and=> (string-match regexp value)
                                       (lambda (m) (match:substring m 1)))
                                value)))
              (old     (package-version package))
              (old-url (origin-uri (package-source package))))
         (and new
              (upstream-source
               (package (package-name package))
               (version new)
               (urls (list (string-replace-substring old-url old new))))))))

(define %release-manifest-updater
  (upstream-updater
   (name 'release-manifest)
   (description "Updater for packages whose upstream publishes a JSON
release manifest (set the release-manifest package property)")
   (pred manifest-package?)
   (import import-manifest-release)))


;;;
;;; git-head
;;;

(define (git-head-package? package)
  (and (assq-ref (package-properties package) 'git-head)
       (origin? (package-source package))
       (git-reference? (origin-uri (package-source package)))))

(define (remote-branch-commit url branch)
  "Return the commit (a hex string) BRANCH points to at URL, or #f."
  (libgit2-init!)
  (dynamic-wind
    (const #t)
    (lambda ()
      (let* ((dir    (mkdtemp (string-append (or (getenv "TMPDIR") "/tmp")
                                             "/git-head-XXXXXX")))
             (repo   (repository-init dir #t))
             (remote (remote-create-anonymous repo url)))
        (remote-connect remote)
        (let ((head (find (lambda (h)
                            (string=? (remote-head-name h)
                                      (string-append "refs/heads/" branch)))
                          (remote-ls remote))))
          (remote-disconnect remote)
          (repository-close! repo)
          (system* "rm" "-rf" dir)
          (and head (oid->string (remote-head-oid head))))))
    libgit2-shutdown!))

(define* (import-git-head package #:key version partial-version?)
  (and (not version)
       (let* ((ref    (origin-uri (package-source package)))
              (branch (assq-ref (package-properties package) 'git-head))
              (commit (remote-branch-commit (git-reference-url ref) branch))
              (old    (package-version package)))
         (and commit
              (upstream-source
               (package (package-name package))
               (version
                (if (string=? commit (git-reference-commit ref))
                    old
                    ;; OLD is "BASE-REVISION.SHORT" from git-version.
                    (match (string-match "^(.*)-([0-9]+)\\.[0-9a-f]+$" old)
                      (#f (git-version old "1" commit))
                      (m  (git-version (match:substring m 1)
                                       (number->string
                                        (1+ (string->number
                                             (match:substring m 2))))
                                       commit)))))
               (urls (git-reference (inherit ref) (commit commit))))))))

(define %git-head-updater
  (upstream-updater
   (name 'git-head)
   (description "Updater for git-fetch packages that track a branch tip
(set the git-head package property to the branch name)")
   (pred git-head-package?)
   (import import-git-head)))


;;;
;;; dependent-go-mod
;;;

(define (go-import-path package)
  (match (memq #:import-path (package-arguments package))
    ((_ (? string? path) . _) path)
    (_ #f)))

(define (dependent-go-mod-package? package)
  (and (assq-ref (package-properties package) 'dependent-go-mod)
       (go-import-path package)
       (origin? (package-source package))
       (git-reference? (origin-uri (package-source package)))))

(define (go-proxy-url module file)
  ;; The proxy protocol escapes uppercase letters as "!" plus lowercase.
  (string-append "https://proxy.golang.org/"
                 (regexp-substitute/global
                  #f "[A-Z]" module
                  'pre
                  (lambda (m)
                    (string-append "!" (string-downcase (match:substring m))))
                  'post)
                 "/" file))

(define latest-go-mod
  ;; Memoized since several packages usually share a dependent.
  (memoize
   (lambda (module)
     "Return the go.mod of the latest release of MODULE as a string, or #f."
     (and-let* ((info    (json-fetch (go-proxy-url module "@latest")))
                (version (assoc-ref info "Version")))
       (call-with-port (http-fetch
                        (go-proxy-url module
                                      (string-append "@v/" version ".mod")))
         get-string-all)))))

(define (go-mod-requirement go-mod module)
  "Return the version of MODULE that GO-MOD requires, directly or not,
without its \"v\" prefix, or #f."
  (let ((rx (make-regexp (string-append "^[ \t]*(require[ \t]+)?"
                                        (regexp-quote module)
                                        "[ \t]+v([^ \t]+)[ \t]*(//.*)?$"))))
    (any (lambda (line)
           (and=> (regexp-exec rx line) (cut match:substring <> 2)))
         (string-split go-mod #\newline))))

(define (go-module-commit module version)
  "Return the commit of MODULE at VERSION as recorded by the proxy, falling
back to the conventional tag name."
  (let* ((info   (json-fetch (go-proxy-url module
                                           (string-append "@v/v" version
                                                          ".info"))))
         (origin (assoc-ref (or info '()) "Origin")))
    (or (assoc-ref (or origin '()) "Hash")
        (string-append "v" version))))

(define* (import-dependent-go-mod package #:key version partial-version?)
  (and-let* (((not version))
             (dependent (assq-ref (package-properties package)
                                  'dependent-go-mod))
             (module    (go-import-path package))
             (go-mod    (latest-go-mod dependent))
             (new       (go-mod-requirement go-mod module))
             (ref       (origin-uri (package-source package))))
    (upstream-source
     (version new)
     (urls (if (string=? new (package-version package))
               ref
               (git-reference
                (inherit ref)
                (commit (go-module-commit module new)))))
     (package (package-name package)))))

(define %dependent-go-mod-updater
  (upstream-updater
   (name 'dependent-go-mod)
   (description "Updater for Go modules that follow the version required by
another module (set the dependent-go-mod package property to its path)")
   (pred dependent-go-mod-package?)
   (import import-dependent-go-mod)))
