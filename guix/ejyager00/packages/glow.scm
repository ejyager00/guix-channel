(define-module (ejyager00 packages glow)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix gexp)
  #:use-module (guix build-system go)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages golang-build)
  #:use-module (gnu packages golang-check)
  #:use-module (gnu packages golang-web)
  #:use-module (gnu packages golang-xyz))

(define %glow-import-path "charm.land/glow/v3")

;; The Go modules below are packaged only for Glow, so have 'guix refresh'
;; follow the versions its go.mod requires instead of their latest releases.
(define %glow-dependency-properties
  `((dependent-go-mod . ,%glow-import-path)))

(define-public go-charm-land-glamour-v2
  (package
    (name "go-charm-land-glamour-v2")
    ;; Glow pins this revision for its shared image cache, which is not part
    ;; of any glamour release yet.
    (version "2.0.2-0.20261125143641-1dec67b96dcb")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/charmbracelet/glamour")
             ;; The commit is not on any branch, so it can only be fetched by
             ;; its full hash, which 'go-version->git-ref' cannot provide.
             (commit "1dec67b96dcbdcea86b50a26b9662870a5516811")))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1yjx1vbr229hsakxm9naa29rwcqbsm1ashs1ragk9m261q2919jb"))
       (snippet
        #~(begin
            (use-modules (guix build utils))
            ;; Submodule with its own go.mod file.
            (delete-file-recursively "examples")))))
    (build-system go-build-system)
    (arguments
     (list
      #:embed-files #~(list ".*\\.xml")
      #:import-path "charm.land/glamour/v2"
      ;; The expected output of these tests is specific to the syntax
      ;; highlighting of chroma 2.14; Guix has a newer version.
      #:test-flags
      #~(list "-skip" (string-join
                       (list "TestRenderHelpers"
                             "TestRenderer$/code_block"
                             "TestRendererIssues/(48|79|107|257)"
                             "TestTermRenderer"
                             "TestWithChromaFormatter")
                       "|"))))
    (propagated-inputs
     (list go-charm-land-lipgloss-v2
           go-github-com-alecthomas-chroma-v2
           go-github-com-charmbracelet-x-ansi
           go-github-com-charmbracelet-x-exp-golden
           go-github-com-charmbracelet-x-exp-slice
           go-github-com-microcosm-cc-bluemonday
           go-github-com-srwiley-oksvg
           go-github-com-srwiley-rasterx
           go-github-com-yuin-goldmark
           go-github-com-yuin-goldmark-emoji
           go-golang-org-x-image
           go-golang-org-x-text))
    (properties %glow-dependency-properties)
    (home-page "https://charm.land/glamour")
    (synopsis "Stylesheet-based Markdown rendering for terminals")
    (description
     "Glamour renders Markdown documents and templates on ANSI compatible
terminals.  It supports custom stylesheets and comes with a set of default
themes.")
    (license license:expat)))

(define-public go-github-com-alecthomas-chroma-v3
  (package
    (name "go-github-com-alecthomas-chroma-v3")
    (version "3.0.0")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/alecthomas/chroma")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "12qffaddnvk3llwnqbxy8jhz54q2a0ys58ij05iqk0zv79pb9cmg"))
       (snippet
        #~(begin
            (use-modules (guix build utils))
            ;; Submodules with their own go.mod files.
            (delete-file-recursively "cmd")))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/alecthomas/chroma/v3"
      ;; The 'patch-source-shebangs' phase alters the input of this test.
      #:test-flags
      #~(list "-skip" "TestLexers$/^Awk$/testdata/^awk\\.actual$")))
    (native-inputs
     (list go-github-com-alecthomas-assert-v2
           go-github-com-alecthomas-repr))
    (propagated-inputs
     (list go-github-com-dlclark-regexp2-v2))
    (properties %glow-dependency-properties)
    (home-page "https://github.com/alecthomas/chroma")
    (synopsis "General purpose syntax highlighter in pure Go")
    (description
     "Chroma takes source code and other structured text and converts it into
syntax highlighted HTML, ANSI-coloured text, and other formats.")
    (license license:expat)))

(define-public go-github-com-caarlos0-env-v11
  (package
    (name "go-github-com-caarlos0-env-v11")
    (version "11.3.1")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/caarlos0/env")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1q30mdayk7k2lv12cbmbg0sww1ygl6g8q8jkb0f52gkvvmb4wm4n"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/caarlos0/env/v11"))
    (properties %glow-dependency-properties)
    (home-page "https://github.com/caarlos0/env")
    (synopsis "Library to parse environment variables into structs")
    (description
     "@code{env} is a simple, zero-dependencies library to parse environment
variables into structs.")
    (license license:expat)))

(define-public go-github-com-charmbracelet-x-editor
  (package
    (name "go-github-com-charmbracelet-x-editor")
    (version "0.1.0")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/charmbracelet/x")
             (commit (go-version->git-ref version #:subdir "editor"))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0dl09xqvffrv7hxhvq68kdrvkn4qgdxkic5c4sjc6c8xzs9j7bj9"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/charmbracelet/x/editor"
      #:unpack-path "github.com/charmbracelet/x"))
    (properties %glow-dependency-properties)
    (home-page "https://github.com/charmbracelet/x")
    (synopsis "Open files in an external editor from Go")
    (description
     "This package provides functionality for opening files in external
editors from a Go program, honoring the @code{VISUAL} and @code{EDITOR}
environment variables.")
    (license license:expat)))

(define-public go-github-com-dlclark-regexp2-v2
  (package
    (name "go-github-com-dlclark-regexp2-v2")
    (version "2.10.1")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/dlclark/regexp2")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1kbxq79dy6b325vmn6si1d1mpfl91gb7pcq8f05qpf3n93lm9kl2"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/dlclark/regexp2/v2"
      ;; Time-sensitive tests, skipped for version 1 in Guix as well.
      #:test-flags
      #~(list "-skip" "TestDeadline|TestStopTimeoutClock")))
    (properties %glow-dependency-properties)
    (home-page "https://github.com/dlclark/regexp2")
    (synopsis "Full featured regular expressions for Go")
    (description
     "Regexp2 is a feature-rich regular expression engine for Go, with
support for backtracking constructs such as lookaround and backreferences.")
    (license license:expat)))

(define-public go-github-com-muesli-gitcha
  (package
    (name "go-github-com-muesli-gitcha")
    (version "0.3.0")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/muesli/gitcha")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0726w3cg4c22jgh82dii6ygmwm5wsii660wra5xhgjmbqrr8i4pn"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/muesli/gitcha"
      ;; Requires a real .git directory, which is not present in the
      ;; build sandbox's source checkout.
      #:test-flags #~(list "-skip" "TestGitRepoForPath")))
    (propagated-inputs (list go-github-com-sabhiram-go-gitignore))
    (properties %glow-dependency-properties)
    (home-page "https://github.com/muesli/gitcha")
    (synopsis "Go helpers for working with Git repositories")
    (description
     "Gitcha provides Go helpers to locate Git repository directories, find
files while respecting @file{.gitignore} patterns, and check whether a path
is part of a Git repository.")
    (license license:expat)))

(define-public go-github-com-muesli-go-app-paths
  (package
    (name "go-github-com-muesli-go-app-paths")
    (version "0.2.2")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/muesli/go-app-paths")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "19g7fzyqg8d0nkb50h1rjk3q87v0yd1g9mh55ywgw85m5cji3w69"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/muesli/go-app-paths"
      ;; These expect XDG directories to exist on the filesystem, which is
      ;; not the case in the build sandbox.
      #:test-flags #~(list "-skip" "TestConfigLookups|TestDataLookups")))
    (propagated-inputs (list go-github-com-mitchellh-go-homedir))
    (properties %glow-dependency-properties)
    (home-page "https://github.com/muesli/go-app-paths")
    (synopsis "Platform-specific application paths")
    (description
     "This package lets you retrieve platform-specific paths, such as
directories for app data, cache, config, and logs.  It is fully compliant
with the XDG Base Directory Specification on Unix, and also provides
implementations for @code{macOS} and Windows.")
    (license license:expat)))

(define-public go-github-com-srwiley-oksvg
  (package
    (name "go-github-com-srwiley-oksvg")
    (version "0.0.0-20221011165216-be6e8873101c")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/srwiley/oksvg")
             (commit (go-version->git-ref version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0add9sgvgnjlr5admgwj6hq3cwki2c2gjllwyrqkmb74q5izm5lm"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/srwiley/oksvg"))
    (propagated-inputs
     (list go-github-com-srwiley-rasterx
           go-golang-org-x-image
           go-golang-org-x-net))
    (properties %glow-dependency-properties)
    (home-page "https://github.com/srwiley/oksvg")
    (synopsis "SVG renderer for Go")
    (description
     "Oksvg parses and renders a partial implementation of the SVG 2.0
specification, using @code{rasterx} for rasterization.")
    (license license:bsd-3)))

(define-public go-github-com-srwiley-rasterx
  (package
    (name "go-github-com-srwiley-rasterx")
    (version "0.0.0-20220730225603-2ab79fcdd4ef")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/srwiley/rasterx")
             (commit (go-version->git-ref version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1bwb986i3l35yghss002xbbbn4mqg8w9dbvib55s2zvyy89r4ygx"))))
    (build-system go-build-system)
    (arguments
     (list
      #:import-path "github.com/srwiley/rasterx"))
    (propagated-inputs
     (list go-golang-org-x-image))
    (properties %glow-dependency-properties)
    (home-page "https://github.com/srwiley/rasterx")
    (synopsis "Path stroking and filling rasterizer for Go")
    (description
     "Rasterx is an anti-aliased rasterizer implementing path stroking
functions capable of SVG 2.0 compliant @samp{arc} joins and explicit loop
closing.")
    (license license:bsd-3)))

(define-public glow
  (package
    (name "glow")
    (version "3.1.0")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/charmbracelet/glow")
             (commit (string-append "v" version))))
       (file-name (git-file-name name version))
       (sha256
        (base32 "1irfagd6yzr4g5av9g6svxd2dakqa5f2m2p4h2k646mi8mnzmc6c"))))
    (build-system go-build-system)
    (arguments
     (list
      #:install-source? #f
      #:build-flags
      #~(list (string-append "-ldflags=-X main.Version=" #$version))
      ;; Needed to include (rather than symlink) the transitive chroma-v2
      ;; style/lexer XML assets that glamour embeds via go:embed; Go
      ;; rejects symlinked embed targets as "irregular files".
      #:embed-files #~(list ".*\\.xml")
      #:import-path %glow-import-path
      #:phases
      #~(modify-phases %standard-phases
          ;; The "/v3" import path suffix makes Go name the installed
          ;; binary "v3"; rename it to the expected "glow".
          (add-after 'install 'rename-binary
            (lambda _
              (with-directory-excursion #$output
                (rename-file "bin/v3" "bin/glow")))))))
    (native-inputs
     (list go-charm-land-bubbles-v2
           go-charm-land-bubbletea-v2
           go-charm-land-glamour-v2
           go-charm-land-lipgloss-v2
           go-github-com-atotto-clipboard
           go-github-com-caarlos0-env-v11
           go-github-com-charmbracelet-log
           go-github-com-charmbracelet-ultraviolet
           go-github-com-charmbracelet-x-ansi
           go-github-com-charmbracelet-x-editor
           go-github-com-dustin-go-humanize
           go-github-com-fsnotify-fsnotify
           go-github-com-mattn-go-runewidth
           go-github-com-mitchellh-go-homedir
           go-github-com-muesli-cancelreader
           go-github-com-muesli-gitcha
           go-github-com-muesli-go-app-paths
           go-github-com-muesli-mango-cobra
           go-github-com-muesli-reflow
           go-github-com-muesli-roff
           go-github-com-muesli-termenv
           go-github-com-rivo-uniseg
           go-github-com-sahilm-fuzzy
           go-github-com-spf13-cobra
           go-github-com-spf13-viper
           go-golang-org-x-sys
           go-golang-org-x-term
           go-golang-org-x-text
           go-mvdan-cc-sh-v3))
    (home-page "https://github.com/charmbracelet/glow")
    (synopsis "Terminal-based markdown reader")
    (description
     "Glow is a terminal-based markdown reader.  It renders local files,
piped input, or documents fetched from GitHub, GitLab, or a Glow-compatible
content server, and provides a TUI file browser with a built-in pager for
navigating a directory of documents.")
    (license license:expat)))
