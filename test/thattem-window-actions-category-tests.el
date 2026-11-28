;;; thattem-window-actions-category-tests.el --- Candidate filtering -*- lexical-binding: t; -*-

;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; Exercise configurable categories and the deliberate all-buffer policy.

;;; Code:

(require 'thattem-window-actions-test-helper)

(ert-deftest thattem-window-actions-test--help-category-excludes-code ()
  "Navigation among help buffers skips ordinary buffers in either direction."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" help-mode) (b "wa-b" emacs-lisp-mode) (c "wa-c" help-mode))
    (thattem-window-actions-test--with-candidates (list a b c)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) c))
      (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer c) a)))))

(ert-deftest thattem-window-actions-test--parent-and-derived-modes-share-category ()
  "Compilation and its derived grep mode share the shell category."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" compilation-mode) (b "wa-b" help-mode) (c "wa-c" grep-mode))
    (thattem-window-actions-test--with-candidates (list a b c)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) c))
      (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer c) a)))))

(ert-deftest thattem-window-actions-test--ordinary-modes-share-fallback-category ()
  "Different ordinary major modes share the uncategorized ring."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" emacs-lisp-mode) (b "wa-b" help-mode) (c "wa-c" text-mode))
    (thattem-window-actions-test--with-candidates (list b c a)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) c))
      (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer c) a)))))

(ert-deftest thattem-window-actions-test--fundamental-category-is-separate ()
  "Fundamental buffers do not join ordinary editing buffers by default."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" fundamental-mode) (b "wa-b" emacs-lisp-mode) (c "wa-c" fundamental-mode))
    (thattem-window-actions-test--with-candidates (list a b c)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) c))
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer b) b)))))

(ert-deftest thattem-window-actions-test--nil-category-list-includes-all-modes ()
  "With no configured categories all nonminibuffer modes share a ring."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" help-mode) (b "wa-b" compilation-mode) (c "wa-c" text-mode))
    (let ((thattem-special-mode-list nil))
      (thattem-window-actions-test--with-candidates (list a b c)
        (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) b))
        (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer a) c))))))

(ert-deftest thattem-window-actions-test--custom-category-list ()
  "A user-supplied category can combine otherwise unrelated major modes."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" text-mode) (b "wa-b" help-mode) (c "wa-c" emacs-lisp-mode))
    (let ((thattem-special-mode-list '((text-mode emacs-lisp-mode) (help-mode))))
      (thattem-window-actions-test--with-candidates (list a b c)
        (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) c))
        (should (eq (thattem-window-actions-test--run #'thattem-next-buffer b) b))))))

(ert-deftest thattem-window-actions-test--minibuffer-never-candidate ()
  "A minibuffer sharing the starting major mode is still excluded."
  (thattem-window-actions-test--with-buffers ((a "wa-a" fundamental-mode))
    (let ((mini (window-buffer (minibuffer-window))))
      (with-current-buffer mini
        (let ((major-mode 'fundamental-mode))
          (thattem-window-actions-test--with-candidates (list a mini)
            (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) a))
            (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer a) a))))))))

(ert-deftest thattem-window-actions-test--hidden-nonminibuffer-is-included ()
  "The rewritten policy includes space-prefixed nonminibuffer buffers."
  (thattem-window-actions-test--with-buffers ((a "wa-a" help-mode) (b " wa-hidden" help-mode))
    (thattem-window-actions-test--with-candidates (list a b)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) b)))))

(ert-deftest thattem-window-actions-test--frame-predicate-does-not-restrict-ring ()
  "A core navigation predicate cannot create the old infinite search."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" help-mode) (b "wa-b" emacs-lisp-mode) (c "wa-c" help-mode))
    (set-frame-parameter nil 'buffer-predicate (lambda (buffer) (eq buffer b)))
    (set-window-buffer nil a)
    (set-window-prev-buffers nil (list (list b 1 1)))
    (set-window-next-buffers nil (list b))
    (thattem-window-actions-test--with-candidates (list a b c)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) c))
      (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer a) c)))))

(ert-deftest thattem-window-actions-test--history-does-not-change-name-order ()
  "Candidates and core window history may disagree without changing the ring."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" help-mode) (b "wa-b" help-mode) (c "wa-c" help-mode))
    (set-window-buffer nil a)
    (set-window-prev-buffers nil (list (list c 1 1) (list b 1 1)))
    (set-window-next-buffers nil (list c))
    (thattem-window-actions-test--with-candidates (list c b a)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) b)))))

;;; thattem-window-actions-category-tests.el ends here
