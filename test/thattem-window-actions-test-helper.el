;;; thattem-window-actions-test-helper.el --- Navigation fixtures -*- lexical-binding: t; -*-

;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; Load real dependencies.  Candidate lists are controlled at the buffer-list
;; boundary; filtering, sorting, switching and window history remain production
;; behavior.  No minor mode is enabled by this library.

;;; Code:

(require 'ert)
(require 'cl-lib)
(require 'help-mode)
(require 'grep)
(require 'thattem-window-actions)

(defmacro thattem-window-actions-test--with-buffers (specifications &rest body)
  "Create buffers from SPECIFICATIONS, then run BODY.
Each specification is (VARIABLE NAME MODE).  VARIABLE is bound to a fresh
buffer.  MODE runs normally.  Restore windows, buffer selection, frame
predicate and navigation parameters on success or error, then kill fixtures."
  (declare (indent 1) (debug (sexp body)))
  (let ((bindings (mapcar (lambda (spec)
                           `(,(nth 0 spec) (generate-new-buffer ,(nth 1 spec))))
                         specifications))
        (variables (mapcar #'car specifications)))
    `(let ((saved-frame (selected-frame))
           (saved-predicate (frame-parameter nil 'buffer-predicate))
           (saved-order (buffer-list (selected-frame)))
           (saved-window-data
            (mapcar (lambda (window)
                      (list window (window-parameters window)
                            (window-prev-buffers window)
                            (window-next-buffers window)
                            (window-dedicated-p window)))
                    (window-list nil 'nomini))))
       (unwind-protect
           (save-current-buffer
             (save-window-excursion
               (let ,bindings
                 (unwind-protect
                     (progn
                       ,@(mapcar (lambda (spec)
                                   `(with-current-buffer ,(car spec) (,(nth 2 spec))))
                                 specifications)
                       ,@body)
                   (set-frame-parameter saved-frame 'buffer-predicate saved-predicate)
                   (dolist (window (window-list saved-frame 'nomini))
                     (set-window-dedicated-p window nil))
                   ,@(mapcar (lambda (variable)
                               `(when (buffer-live-p ,variable) (kill-buffer ,variable)))
                             variables)))))
         (dolist (entry saved-window-data)
           (let ((window (nth 0 entry)))
             (when (window-live-p window)
               (dolist (parameter (window-parameters window))
                 (set-window-parameter window (car parameter) nil))
               (dolist (parameter (nth 1 entry))
                 (set-window-parameter window (car parameter) (cdr parameter)))
               (set-window-prev-buffers window (nth 2 entry))
               (set-window-next-buffers window (nth 3 entry))
               (set-window-dedicated-p window (nth 4 entry)))))
         ;; Switching legitimately changes recency; restore the caller's ordering.
         (dolist (buffer saved-order)
           (when (buffer-live-p buffer) (bury-buffer buffer)))))))

(defmacro thattem-window-actions-test--with-candidates (buffers &rest body)
  "Make BUFFERS the no-argument candidate list while running BODY.
Calls specifying a frame still use the real `buffer-list'."
  (declare (indent 1) (debug (form body)))
  `(let ((original-buffer-list (symbol-function 'buffer-list))
         (candidates ,buffers))
     (cl-letf (((symbol-function 'buffer-list)
                (lambda (&optional frame)
                  (if frame (funcall original-buffer-list frame)
                    (copy-sequence candidates)))))
       ,@body)))

(defun thattem-window-actions-test--run (command buffer)
  "Display BUFFER and invoke COMMAND with the same current buffer."
  (set-window-buffer (selected-window) buffer)
  (set-buffer buffer)
  (funcall command)
  (window-buffer (selected-window)))

(provide 'thattem-window-actions-test-helper)
;;; thattem-window-actions-test-helper.el ends here
