;;; thattem-window-actions-navigation-tests.el --- Ordered navigation -*- lexical-binding: t; -*-

;; SPDX-License-Identifier: GPL-3.0-or-later

;;; Commentary:

;; Test the alphabetical, category-filtered ring, not core previous/next history.

;;; Code:

(require 'thattem-window-actions-test-helper)

(ert-deftest thattem-window-actions-test--next-alphabetical-ring ()
  "Next follows buffer names rather than the candidate input order."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" help-mode) (b "wa-b" help-mode) (c "wa-c" help-mode))
    (thattem-window-actions-test--with-candidates (list c b a)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) b))
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer b) c))
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer c) a)))))

(ert-deftest thattem-window-actions-test--previous-alphabetical-ring ()
  "Previous traverses the same ring in reverse, including wraparound."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" help-mode) (b "wa-b" help-mode) (c "wa-c" help-mode))
    (thattem-window-actions-test--with-candidates (list b a c)
      (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer a) c))
      (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer c) b))
      (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer b) a)))))

(ert-deftest thattem-window-actions-test--single-member-is-stable ()
  "Both directions leave a category's only buffer displayed."
  (thattem-window-actions-test--with-buffers ((a "wa-only" help-mode))
    (thattem-window-actions-test--with-candidates (list a)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) a))
      (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer a) a)))))

(ert-deftest thattem-window-actions-test--two-members-toggle ()
  "Both directions select the other member of a two-buffer ring."
  (thattem-window-actions-test--with-buffers ((a "wa-a" help-mode) (b "wa-b" help-mode))
    (thattem-window-actions-test--with-candidates (list a b)
      (dolist (command '(thattem-next-buffer thattem-previous-buffer))
        (should (eq (thattem-window-actions-test--run command a) b))
        (should (eq (thattem-window-actions-test--run command b) a))))))

(ert-deftest thattem-window-actions-test--unicode-space-percent-names ()
  "Unicode, spaces and percent signs remain valid sortable names."
  (thattem-window-actions-test--with-buffers
      ((a "wa- a" help-mode) (b "wa-100%" help-mode) (c "wa-中文" help-mode))
    (thattem-window-actions-test--with-candidates (list c b a)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) b))
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer b) c))
      (should (eq (thattem-window-actions-test--run #'thattem-previous-buffer a) c)))))

(ert-deftest thattem-window-actions-test--rename-changes-order ()
  "A later call reflects renamed buffers rather than a stale cached ring."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" help-mode) (b "wa-b" help-mode) (c "wa-c" help-mode))
    (thattem-window-actions-test--with-candidates (list c a b)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) b))
      (with-current-buffer b (rename-buffer "wa-z"))
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) c)))))

(ert-deftest thattem-window-actions-test--killed-buffer-leaves-ring ()
  "Killed members disappear when the live candidate list is rebuilt."
  (thattem-window-actions-test--with-buffers
      ((a "wa-a" help-mode) (b "wa-b" help-mode) (c "wa-c" help-mode))
    (kill-buffer b)
    (thattem-window-actions-test--with-candidates (list c a)
      (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) c)))))

(ert-deftest thattem-window-actions-test--real-buffer-list-integration ()
  "Real buffer enumeration includes a distinct test-only derived category."
  (let ((old-parents (get 'thattem-window-actions-test-mode 'derived-mode-parent)))
    (unwind-protect
        (progn
          (put 'thattem-window-actions-test-mode 'derived-mode-parent 'help-mode)
          (thattem-window-actions-test--with-buffers
              ((a "wa-real-a" help-mode) (b "wa-real-b" help-mode))
            (with-current-buffer a (setq major-mode 'thattem-window-actions-test-mode))
            (with-current-buffer b (setq major-mode 'thattem-window-actions-test-mode))
            (let ((thattem-special-mode-list '((thattem-window-actions-test-mode))))
              (should (eq (thattem-window-actions-test--run #'thattem-next-buffer a) b))
              (should (eq (thattem-window-actions-test--run #'thattem-next-buffer b) a)))))
      (if old-parents
          (put 'thattem-window-actions-test-mode 'derived-mode-parent old-parents)
        (cl-remprop 'thattem-window-actions-test-mode 'derived-mode-parent)))))

;;; thattem-window-actions-navigation-tests.el ends here
