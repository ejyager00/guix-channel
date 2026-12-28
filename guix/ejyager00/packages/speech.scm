(define-module (ejyager00 packages speech)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix build-system pyproject)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages check)
  #:use-module (gnu packages machine-learning)
  #:use-module (gnu packages python-build)
  #:use-module (gnu packages python-xyz)
  #:use-module (gnu packages speech))

(define-public python-dlinfo
  (package
    (name "python-dlinfo")
    (version "2.0.0")
    (source
     (origin
       (method url-fetch)
       (uri (pypi-uri "dlinfo" version))
       (sha256
        (base32 "05ry8csn47x4f4z6mjijfl2qkphbrk1v37nw9ihbq08xyl2br8l8"))))
    (build-system pyproject-build-system)
    (native-inputs
     (list python-pytest python-setuptools python-setuptools-scm python-wheel))
    (home-page "https://github.com/fphammerle/python-dlinfo")
    (synopsis "Python wrapper for libc's dlinfo")
    (description
     "This package wraps the C library's @code{dlinfo} function, which reports
information about a dynamically loaded object such as the path it was loaded
from.")
    (license license:expat)))

(define-public python-phonemizer
  (package
    (name "python-phonemizer")
    (version "3.6.0")
    (source
     (origin
       (method url-fetch)
       (uri (pypi-uri "phonemizer" version))
       (sha256
        (base32 "0qcj5h78h502x0z6v07f0j6nxx866nna7qc9ipsxw8rsfybwh24q"))))
    (build-system pyproject-build-system)
    (arguments
     (list
      ;; Only the espeak backend is wired up; festival, mbrola and the
      ;; optional segments backend are not packaged (test_punctuation imports
      ;; all of them).
      #:test-flags
      #~(list "test/test_espeak.py" "test/test_espeak_wrapper.py"
              "test/test_separator.py"
              "test/test_utils.py")
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'use-guix-espeak-ng
            ;; ctypes.util.find_library cannot see store paths, so have
            ;; _find_library resolve espeak-ng to ours.  Patching inside
            ;; _find_library (rather than at its call site) keeps tests that
            ;; stub it out meaningful.  PHONEMIZER_ESPEAK_LIBRARY and
            ;; set_library() still take precedence.
            (lambda* (#:key inputs #:allow-other-keys)
              (substitute* "phonemizer/backend/espeak/wrapper.py"
                (("( *)return ctypes\\.util\\.find_library\\(libname\\)"
                  all indent)
                 (string-append
                  indent "if libname == \"espeak-ng\":\n"
                  indent "    return "
                  (format #f "~s"
                          (search-input-file inputs "lib/libespeak-ng.so"))
                  "\n" all))))))))
    (native-inputs (list python-pytest python-setuptools python-wheel))
    (inputs (list espeak-ng))
    (propagated-inputs
     (list python-attrs python-dlinfo python-joblib python-typing-extensions))
    (home-page "https://github.com/bootphon/phonemizer")
    (synopsis "Text to phones transcription library")
    (description
     "Phonemizer converts text into phonetic transcriptions for several
languages.  This package enables its espeak-ng backend, which Kokoro text to
speech uses for grapheme-to-phoneme conversion.")
    (license license:gpl3+)))

(define-public python-kokoro-onnx
  (package
    (name "python-kokoro-onnx")
    (version "0.7.0")
    (source
     (origin
       (method url-fetch)
       (uri (pypi-uri "kokoro_onnx" version))
       (sha256
        (base32 "0cajbh9sx1frdxz5k10qy09g3bs5wblpf1nkyappz70b93gib4ag"))))
    (build-system pyproject-build-system)
    (arguments
     (list
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'use-guix-espeak-ng
            ;; espeakng-loader only ships a bundled prebuilt libespeak-ng.
            ;; Without it upstream falls back to ctypes.util.find_library,
            ;; which cannot see store paths, so default to Guix's espeak-ng.
            ;; PHONEMIZER_ESPEAK_LIBRARY and EspeakConfig still override it.
            (lambda* (#:key inputs #:allow-other-keys)
              (let ((lib (search-input-file inputs "lib/libespeak-ng.so"))
                    (data (search-input-directory inputs
                                                  "share/espeak-ng-data")))
                (substitute* "src/kokoro_onnx/tokenizer.py"
                  (("or config\\.lib_path")
                   (format #f "or config.lib_path or ~s" lib))
                  (("data_path = config\\.data_path")
                   (format #f "data_path = config.data_path or ~s" data)))
                (substitute* "pyproject.toml"
                  (("^ *\"espeakng-loader[^\"]*\",\n") ""))))))))
    (native-inputs (list python-hatchling python-pytest))
    (inputs (list espeak-ng))
    (propagated-inputs
     (list `(,onnxruntime "python") python-numpy python-phonemizer))
    (home-page "https://github.com/thewh1teagle/kokoro-onnx")
    (synopsis "Kokoro text to speech with ONNX Runtime")
    (description
     "This package runs the Kokoro-82M text to speech model with ONNX Runtime.
Model and voice files are not included; they are downloaded separately.")
    (license license:expat)))
