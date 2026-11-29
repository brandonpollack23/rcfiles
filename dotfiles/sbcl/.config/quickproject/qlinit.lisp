;;;; qlinit.lisp: what the qlinit zsh function (.zshrc) runs, with
;;;; `sbcl --non-interactive --load`. It makes a quickproject skeleton from
;;;; template/ next to this file, with what qlinit asked for, in QLINIT_*
;;;; variables (environment variables, so nothing is quoted into Lisp), and its
;;;; qlfile; qlinit then has qlot install the libraries into the project.

(ql:quickload "quickproject" :silent t)

(defun qlinit-env (name &optional (default ""))
  (let ((value (sb-ext:posix-getenv name)))
    (if (plusp (length value)) value default)))

;;; A dependency is a system from Quicklisp, which qlot has without being told,
;;; or owner/repo, a GitHub repository whose system is named after the repo,
;;; which goes in the qlfile.
(defun github-repo-p (dependency)
  (find #\/ dependency))

(defun dependency-system (dependency)
  (intern (string-upcase (subseq dependency (1+ (or (position #\/ dependency) -1))))
          :keyword))

(defun write-qlfile (dir dependencies)
  (with-open-file (s (merge-pathnames "qlfile" dir)
                     :direction :output :if-exists :supersede)
    (format s "# The libraries that aren't in Quicklisp, which qlot has anyway~%~
               # (`qlot add owner/repo` adds one from GitHub, `qlot update` takes~%~
               # their latest); the versions qlot installed are in qlfile.lock.~%")
    (dolist (dependency dependencies)
      (when (github-repo-p dependency)
        (format s "github ~a~%" dependency)))))

(let* ((dir (sb-ext:parse-native-namestring (qlinit-env "QLINIT_DIR")
                                            nil *default-pathname-defaults*
                                            :as-directory t))
       (author (qlinit-env "QLINIT_AUTHOR" quickproject:*author*))
       (license (qlinit-env "QLINIT_LICENSE" "MIT"))
       (description (qlinit-env "QLINIT_DESCRIPTION" nil)) ; nil leaves it out
       (version (qlinit-env "QLINIT_VERSION" "0.0.1"))
       (dependencies (remove "" (uiop:split-string (qlinit-env "QLINIT_DEPENDS")
                                                   :separator '(#\Space #\Tab))
                             :test #'string=))
       (depends-on (mapcar #'dependency-system dependencies)))
  (quickproject:make-project
   dir
   :name (qlinit-env "QLINIT_NAME")
   :author author
   :license license
   :depends-on depends-on
   :template-directory (merge-pathnames "template/"
                                        (uiop:pathname-directory-pathname *load-truename*))
   ;; The template writes the *-lisp ones as Lisp strings, quotes and
   ;; backslashes escaped, into the .asd; the plain ones go in the README.
   ;; With neat-lambda, the main file turns on its #l syntax.
   :template-parameters (list :description description
                              :description-lisp (prin1-to-string description)
                              :author-lisp (prin1-to-string author)
                              :license-lisp (prin1-to-string license)
                              :version-lisp (prin1-to-string version)
                              :neat-lambda (and (member :neat-lambda depends-on) t)))
  (write-qlfile dir dependencies))
