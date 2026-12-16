;;; Updaters for packages in the ejyager00 channel whose upstreams the stock
;;; Guix updaters cannot follow.  `guix refresh' discovers any
;;; <upstream-updater> exported from a (guix import ...) module of a pulled
;;; channel, so these apply once the channel is in `guix describe'.
;;;
;;; Both updaters are opt-in through package properties:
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
;;; rewrites the commit and hash but not the revision in the enclosing `let':
;;; bump that by hand.

(define-module (guix import ejyager00)
  #:use-module (git)
  #:use-module (guix git-download)
  #:use-module (guix import json)
  #:use-module (guix packages)
  #:use-module (guix upstream)
  #:use-module ((guix utils) #:select (string-replace-substring))
  #:use-module (ice-9 match)
  #:use-module (ice-9 regex)
  #:use-module (srfi srfi-1)
  #:export (%release-manifest-updater
            %git-head-updater))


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
