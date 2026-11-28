;;; thattem-window-actions-window-tests.el --- Window and callback cases -*- lexical-binding: t; -*-

;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; Construct callback events explicitly; these tests do not claim GUI dispatch.

;;; Code:

(require 'thattem-window-actions-test-helper)

(ert-deftest thattem-window-actions-test--strong-dedication-rejects-switch ()
  "Both commands reject a strongly dedicated window without changing its buffer."
  (thattem-window-actions-test--with-buffers ((a "wa-a" help-mode) (b "wa-b" help-mode))
    (set-window-buffer nil a)
    (set-window-dedicated-p nil t)
    (dolist (command '(thattem-next-buffer thattem-previous-buffer))
      (with-current-buffer a
        (should-error (funcall command) :type 'user-error))
      (should (eq (window-buffer) a)))))

(ert-deftest thattem-window-actions-test--selected-minibuffer-rejected ()
  "The minibuffer guard rejects navigation before candidate enumeration."
  (thattem-window-actions-test--with-buffers ((a "wa-a" help-mode))
    ;; Real selected minibuffer window, without a recursive minibuffer prompt.
    (select-window (minibuffer-window))
    (should (window-minibuffer-p))
    (dolist (command '(thattem-next-buffer thattem-previous-buffer))
      (should-error (funcall command) :type 'user-error))))

(ert-deftest thattem-window-actions-test--side-window-keeps-its-location ()
  "Navigation in a help side window replaces its buffer without moving it."
  (thattem-window-actions-test--with-buffers ((a "wa-a" help-mode) (b "wa-b" help-mode))
    (let ((window (display-buffer-in-side-window a '((side . right)))))
      (select-window window)
      (thattem-window-actions-test--with-candidates (list a b)
        (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) b))
        (should (eq (selected-window) window))
        (should (eq (window-parameter window 'window-side) 'right))))))

(ert-deftest thattem-window-actions-test--mouse-callback-targets-nonselected-window ()
  "Both wrappers navigate the event window and restore the caller selection."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" help-mode) (b "wa-b" help-mode) (c "wa-c" emacs-lisp-mode))
    (delete-other-windows)
    (set-window-buffer nil c)
    (let* ((caller (selected-window))
           (target (split-window-right)))
      (set-buffer c)
      (dolist (area '(mode-line header-line))
        (dolist (command '(thattem-mode-line-next-buffer thattem-mode-line-previous-buffer))
          (set-window-buffer target a)
          (thattem-window-actions-test--with-candidates (list a b c)
            (funcall command (list 'wheel-down (list target area '(0 . 0) 0))))
          (should (eq (window-buffer target) b))
          (should (eq (selected-window) caller))
          (should (eq (window-buffer caller) c))
          (should (eq (current-buffer) c)))))))

(ert-deftest thattem-window-actions-test--mouse-error-restores-selection ()
  "A dedicated-target error does not leave the event window selected."
  (thattem-window-actions-test--with-buffers ((a "wa-a" help-mode) (b "wa-b" help-mode))
    (delete-other-windows)
    (set-window-buffer nil a)
    (let ((caller (selected-window)) (target (split-window-right)))
      (set-window-buffer target b)
      (set-window-dedicated-p target t)
      (should-error
       (thattem-mode-line-next-buffer
        (list 'wheel-down (list target 'mode-line '(0 . 0) 0)))
       :type 'user-error)
      (should (eq (selected-window) caller))
      (should (eq (window-buffer target) b)))))

(ert-deftest thattem-window-actions-test--fixture-error-cleanup ()
  "Fixture cleanup restores state after a navigation body signals an error."
  (let ((window (selected-window))
        (buffer (current-buffer))
        (buffers (buffer-list (selected-frame)))
        (parameters (window-parameters))
        (previous (window-prev-buffers))
        (next (window-next-buffers))
        (predicate (frame-parameter nil 'buffer-predicate)))
    (should-error
     (thattem-window-actions-test--with-buffers ((a "wa-error" help-mode))
       (set-window-buffer nil a)
       (set-buffer a)
       (set-window-parameter nil 'quit-restore '(changed))
       (set-window-dedicated-p nil t)
       (set-frame-parameter nil 'buffer-predicate #'ignore)
       (error "Injected failure")))
    (should (eq (selected-window) window))
    (should (eq (current-buffer) buffer))
    (should (equal (buffer-list (selected-frame)) buffers))
    ;; Core retains nil-valued parameter cells; absent and nil are equivalent.
    (should (equal (seq-filter #'cdr (window-parameters))
                   (seq-filter #'cdr parameters)))
    (should (equal (window-prev-buffers) previous))
    (should (equal (window-next-buffers) next))
    (should (eq (frame-parameter nil 'buffer-predicate) predicate))))

;;; thattem-window-actions-window-tests.el ends here
