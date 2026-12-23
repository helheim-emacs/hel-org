;;; hel-org.el --- Hel integration with Org-mode -*- lexical-binding: t; -*-
;;
;; Copyright © 2025-2026 Yuriy Artemyev
;;
;; Author: Yuriy Artemyev <anuvyklack@gmail.com>
;; Maintainer: Yuriy Artemyev <anuvyklack@gmail.com>
;; Version: 2.0.0
;; Homepage: https://github.com/anuvyklack/hel-org
;; Package-Requires: ((emacs "29.1") (hel "2.0.0") (org "9.7") (dash "2.19.1"))
;; SPDX-License-Identifier: GPL-3.0-or-later
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;; Integration Hel with Org-mode.
;;
;;; Code:

(require 'dash)
(require 'hel)
(require 'org)
(require 'org-element)

;;; Keybindings

(add-hook 'org-mode-hook 'hel-org-surround-settings)
(add-hook 'org-mode-hook 'hel-org--use-org-nodes)

(hel-keymap-set org-mode-map :state 'normal
  ;; `J' and `K' keys are already occupied in Hel.
  "H"     'org-shiftleft
  "L"     'org-shiftright

  "M-h"   'org-metaleft
  "M-j"   'org-metadown
  "M-k"   'org-metaup
  "M-l"   'org-metaright

  "M-H"   'org-shiftmetaleft
  "M-J"   'org-shiftmetadown
  "M-K"   'org-shiftmetaup
  "M-L"   'org-shiftmetaright

  "C-S-h" 'org-shiftcontrolleft
  "C-S-j" 'org-shiftcontroldown
  "C-S-k" 'org-shiftcontrolup
  "C-S-l" 'org-shiftcontrolright

  "z u"   'hel-org-up-heading
  "g h"   'hel-org-first-non-blank

  "d"     'hel-org-cut
  "p"     'hel-org-paste-after
  "P"     'hel-org-paste-before
  "="     'org-indent-region
  "<"     'hel-org-<
  ">"     'hel-org->

  "[ RET" 'hel-org-insert-item-above
  "] RET" 'hel-org-insert-item-below

  ;; "C-o"   'org-mark-ring-goto
  ;;         'org-mark-ring-push

  "[ ."   'hel-mark-sentence-backward
  "] ."   'hel-mark-sentence-forward
  "m ."   'hel-mark-sentence

  "m h"   'org-mark-subtree
  "m i h" 'org-mark-subtree)

(with-eval-after-load 'org-table
  (hel-keymap-set org-table-fedit-map :state 'normal
    "z x" 'org-table-fedit-finish
    "Z Z" 'org-table-fedit-finish
    "Z Q" 'org-table-fedit-abort))

;;;; org-calendar

(hel-keymap-set org-read-date-minibuffer-local-map
  "C-l"   'org-calendar-forward-day
  "C-h"   'org-calendar-backward-day
  "C-j"   'org-calendar-forward-week
  "C-k"   'org-calendar-backward-week
  ;;
  "M-l"   'org-calendar-forward-month
  "M-h"   'org-calendar-backward-month
  "M-j"   'org-calendar-forward-year
  "M-k"   'org-calendar-backward-year
  ;;
  "C-S-l" 'org-calendar-forward-month
  "C-S-h" 'org-calendar-backward-month
  "C-S-j" 'org-calendar-forward-year
  "C-S-k" 'org-calendar-backward-year)

(hel-keymap-set org-read-date-minibuffer-local-map :state '(normal insert)
  "C-d"   'org-calendar-scroll-month-left
  "C-u"   'org-calendar-scroll-month-right
  "C-f"   'org-calendar-scroll-three-months-left
  "C-b"   'org-calendar-scroll-three-months-right)

(hel-keymap-set org-read-date-minibuffer-local-map :state 'normal
  "." 'org-calendar-goto-today)

;;;; org-src

(with-eval-after-load 'org-src
  (hel-keymap-set org-src-mode-map :state 'normal
    "z x" 'org-edit-src-save
    "Z Z" 'org-edit-src-exit
    "Z Q" 'org-edit-src-abort
    "C-c C-c" 'org-edit-src-exit))

(add-hook 'org-src-mode-hook 'hel-org--src-h)

(defun hel-org--src-h ()
  (hel-update-active-keymaps)
  (when org-edit-src-persistent-message
    (setq header-line-format
          (let ((ZZ (propertize "Z Z" 'face 'help-key-binding))
                (ZQ (propertize "Z Q" 'face 'help-key-binding)))
            (if org-src--allow-write-back
                (format "Edit, then exit with %s or abort with %s" ZZ ZQ)
              (format "Exit with %s or abort with %s" ZZ ZQ))))))

;;;; org-capture

(with-eval-after-load 'org-capture
  (defvar org-capture-mode-map)
  (hel-keymap-set org-capture-mode-map :state 'normal
    "Z R" 'org-capture-refile
    "Z Z" 'org-capture-finalize
    "Z Q" 'org-capture-kill))

(add-hook 'org-capture-mode-hook 'hel-org--capture-h)

(defun hel-org--capture-h ()
  (hel-update-active-keymaps)
  (setq header-line-format
        (format "Capture buffer.  Finish %s, refile %s, abort `%s'."
                (propertize "Z Z" 'face 'help-key-binding)
                (propertize "Z R" 'face 'help-key-binding)
                (propertize "Z Q" 'face 'help-key-binding))))

;;;; Repeat mode

(put 'hel-org-up-heading 'repeat-map 'org-navigation-repeat-map)

(setq org-navigation-repeat-map
      (define-keymap
        "u" 'hel-org-up-heading))

;;; Advices

(hel-advice-add 'org-mark-subtree :after #'hel-reveal-point-when-on-top)

(hel-advice-add 'org-next-visible-heading     :before #'hel-deactivate-mark-a)
(hel-advice-add 'org-previous-visible-heading :before #'hel-deactivate-mark-a)

(hel-advice-add 'org-shiftleft      :around #'hel-keep-selection-a)
(hel-advice-add 'org-shiftright     :around #'hel-keep-selection-a)
(hel-advice-add 'org-shiftmetaleft  :around #'hel-keep-selection-a)
(hel-advice-add 'org-shiftmetaright :around #'hel-keep-selection-a)

(hel-advice-add 'hel-select :after #'hel-org--reveal-selection-a)

(defun hel-org--reveal-selection-a (&rest _)
  ;; Reveal before Emacs adjusts point away from invisible text. This applies
  ;; to every selection command, including commands run for secondary cursors.
  (when (derived-mode-p 'org-mode)
    (let ((head (hel-selection-head (hel-selection))))
      (when (org-invisible-p head)
        (save-excursion
          (goto-char head)
          (org-fold-show-context))))))

;;; Show full markup while multiple cursors are active

(add-hook 'org-mode-hook 'hel-org-show-emphasis-markers-when-multiple-cursors)

(defun hel-org-show-emphasis-markers-when-multiple-cursors ()
  "Temporary disable `org-hide-emphasis-markers' while there are multiple
cursors in the buffer."
  (when org-hide-emphasis-markers
    (hel-keymap-set org-mode-map
      "<remap> <hel-select-in-selections>" 'hel-org-select-regex       ; s
      "<remap> <hel-split-selections>"     'hel-org-split-region       ; S
      "<remap> <hel-copy-selection>"       'hel-org-copy-selection     ; C
      "<remap> <hel-copy-selection-up>"    'hel-org-copy-selection-up) ; M-c
    (add-hook 'hel-multiple-cursors-mode-hook
              (lambda ()
                (setq-local org-hide-emphasis-markers (not hel-multiple-cursors-mode))
                (font-lock-flush))
              90 t)))

;; s
(hel-define-command hel-org-select-regex (&optional invert)
  "Create new selections for all matches to the regexp entered withing current
selections.

If INVERT is non-nil — create new selections for all regions that NOT match to
entered regexp withing current selections."
  :multiple-cursors nil
  (interactive)
  (let ((org-hide-emphasis-markers nil))
    (font-lock-flush)
    (hel-select-in-selections invert)))

;; S
(hel-define-command hel-org-split-region ()
  "Split each selection according to the regexp entered."
  :multiple-cursors nil
  (interactive)
  (hel-org-select-regex t))

;; C
(hel-define-command hel-org-copy-selection (count)
  "Copy selections COUNT times down if COUNT is positive, or up if negative."
  :multiple-cursors nil
  :merge-selections t
  (interactive "p")
  (setq-local org-hide-emphasis-markers nil)
  (font-lock-flush)
  (redisplay)
  (hel-copy-selection count))

;; M-c
(hel-define-command hel-org-copy-selection-up (count)
  "Copy each selection COUNT times up."
  :multiple-cursors nil
  :merge-selections t
  (interactive "p")
  (hel-org-copy-selection (- count)))

;;; Commands

;; zu
(hel-define-command hel-org-up-heading ()
  "Move up in the outline hierarchy to the parent heading."
  :multiple-cursors nil
  (interactive)
  (hel-disable-multiple-cursors-mode)
  (deactivate-mark)
  (hel-push-point)
  (if (org-at-heading-p)
      (outline-up-heading 1)
    (org-with-limited-levels (org-back-to-heading))))

;; gh
(hel-define-command hel-org-first-non-blank (&optional extend)
  "Move point to beginning of current visible line skipping indentation.
If this is a headline, and `org-special-ctrl-a/e' is not nil or symbol
`reversed', on the first attempt move to where the headline text starts, i.e.
after the stars and after a possible TODO keyword. The same for list item. If
cursor is already at that position, go to the start of the text."
  :multiple-cursors t
  :merge-selections t
  (interactive (list hel-extend-selection))
  (setq this-command 'org-beginning-of-line)
  (let* ((from (hel-selection-head (hel-selection)))
         (to (save-excursion
               (goto-char from)
               (org-beginning-of-line)
               (skip-syntax-forward " " (line-end-position))
               (backward-prefix-chars)
               (point)))
         (dir (if (< from to) 1 -1))
         (start (if (eq last-command this-command)
                    (mark)
                  (let ((start (hel-motion-start from dir)))
                    (if (/= start to) start from)))))
    (hel-move-to-pos start to extend)))

;; org-end-of-line

;; p
(hel-define-command hel-org-paste-after (arg)
  "Paste after selection.
With \\[universal-argument] invokes `yank-rectangle' instead. See `hel-copy'."
  :multiple-cursors t
  :repeat edit
  (interactive "*P")
  (pcase arg
    ('(4) (insert-rectangle killed-rectangle))
    (_ (hel-paste #'org-yank 1))))

;; P
(hel-define-command hel-org-paste-before ()
  "Paste before selection."
  :multiple-cursors t
  :repeat edit
  (interactive "*")
  (hel-paste #'org-yank -1))

;; d
(hel-define-command hel-org-cut ()
  "Kill the selection, using Org-aware deletion for a bare cursor.
A bare cursor deletes its character without adding it to the `kill-ring'."
  :multiple-cursors t
  :merge-selections t
  :repeat edit
  (interactive "*")
  (-let [(selection &as (begin . _end)) (hel-selection)]
    (unless (hel-selection-empty-p selection)
      (if (hel-bare-cursor-p selection)
          (org-delete-char 1)
        (kill-region nil nil t))
      (hel-set-cursor begin)))
  (hel-extend-selection -1))

;; <
(hel-define-command hel-org-< (count)
  "Promote, dedent, move column left.
In items or headings, promote heading/item.
In code blocks, indent lines
In tables, move column to the left."
  :multiple-cursors t
  :repeat edit
  (interactive "p")
  (cl-assert (/= count 0))
  (hel-indent #'hel-org-indent-left count))

(defun hel-org-indent-left (begin end)
  (hel-org--indent begin end -1))

;; >
(hel-define-command hel-org-> (count)
  "Demote, indent, move column right.
In items or headings, demote heading/item.
In code blocks, indent lines.
In tables, move column to the right."
  :multiple-cursors t
  :repeat edit
  (interactive "p")
  (cl-assert (/= count 0))
  (hel-indent #'hel-org-indent-right count))

(defun hel-org-indent-right (begin end)
  (hel-org--indent begin end 1))

(defun hel-org--indent (begin end dir)
  (cond
   ;; heading
   ((org-with-limited-levels
     (save-excursion (goto-char begin) (org-at-heading-p)))
    (org-map-region (if (< dir 0) #'org-do-promote #'org-do-demote)
                    begin end))
   ;; table
   ((org-at-table-p)
    (if (< dir 0)
        (org-table-move-column -1)
      (org-table-move-column)))
   ;; list
   ((and (save-excursion (goto-char begin) (org-at-item-p))
         (<= end (save-excursion (org-end-of-item-list))))
    (let* ((struct (org-list-struct))
           ;; If nil --- we are at the first item of the list with no
           ;; active selection --- indent full list.
           (no-subtree (or (not struct)
                           (not org-list-automatic-rules)
                           (region-active-p)
                           (/= (line-beginning-position)
                               (org-list-get-top-point struct)))))
      (org-list-indent-item-generic dir no-subtree struct)))
   (t
    (funcall (if (< dir 0) #'indent-rigidly-left #'indent-rigidly-right)
             begin end))))


;; [ RET
(hel-define-command hel-org-insert-item-above ()
  "Inserts a new heading, list item or table row above the current one."
  :multiple-cursors t
  :repeat edit
  (interactive)
  (hel-org--insert-item -1))

;; ] RET
(hel-define-command hel-org-insert-item-below ()
  "Inserts a new heading, list item or table row below the current one."
  :multiple-cursors t
  :repeat edit
  (interactive)
  (hel-org--insert-item 1))

(defun hel-org--insert-item (direction)
  (pcase (-> (org-element-at-point)
             (org-element-lineage '( headline inlinetask
                                     plain-list item
                                     table table-row)
                                  :with-self)
             (org-element-type))
    ;; Add a new list item (carrying over checkboxes if necessary)
    ((or 'plain-list 'item)
     (let ((check-box? (save-excursion
                         (org-beginning-of-item)
                         (org-at-item-checkbox-p))))
       (if (< direction 0)
           (org-beginning-of-item)
         (org-end-of-item)
         (skip-chars-backward "\r\n"))
       (org-insert-item check-box?)))
    ;; Add a new table row
    ((or `table `table-row)
     (org-table-insert-row (natnump direction)))
    ;; Otherwise, insert a new heading.
    (_
     ;; We intentionally avoid `org-insert-heading' and the like because they
     ;; impose unpredictable whitespace rules depending on the cursor position.
     ;; It's simpler to express this command's responsibility at a lower level
     ;; than work around all the quirks in org's API.
     (let ((level (or (org-current-level) 1)))
       (if (natnump direction)
           (let (org-insert-heading-respect-content)
             (goto-char (line-end-position))
             (org-end-of-subtree)
             (insert "\n\n" (make-string level ?*) " "))
         ;; else
         (org-back-to-heading)
         (insert (make-string level ?*) " ")
         (save-excursion (insert "\n")))
       (run-hooks 'org-insert-heading-hook))))
  (when (org-invisible-p) (org-fold-show-hidden-entry)))

;;; Structural selection

(cl-defstruct (hel-org-tree-producer
               (:constructor hel-org-tree-producer-create (root))
               (:copier nil))
  "The producer of Org elements as syntax nodes.
Sections are transparent: their elements are children of the enclosing
headline or document root. Nodes include their trailing blank lines."
  (root nil :documentation "The root of the parsed Org element tree."))

(defun hel-org-tree-source ()
  "Return the producer of Org elements in the accessible buffer."
  (let* ((range (cons (point-min) (point-max)))
         (cache-root (when org-element-use-cache
                       (org-element-lineage (org-element-at-point) 'org-data t)))
         (key (cons 'hel-org-tree-producer range)))
    ;; Org invalidates the document root's keys when its text changes, so all
    ;; cursors can share the parsed tree. Narrowing needs a tree of its own.
    (or (and cache-root (org-element-cache-get-key cache-root key))
        (let* ((root (org-element-parse-buffer 'element))
               (producer (hel-org-tree-producer-create root)))
          ;; Org's document root spans the whole buffer even when parsing is
          ;; narrowed. Keep the bounds of the tree that this producer owns.
          (setf (org-element-begin root) (car range)
                (org-element-end root) (cdr range))
          (when cache-root
            (org-element-cache-store-key cache-root key producer))
          producer))))

(defun hel-org--use-org-nodes ()
  "Make structural selection use Org elements in the current buffer."
  (add-hook 'hel-node-source-functions #'hel-org-tree-source nil t))

(cl-defmethod hel-node-on ((producer hel-org-tree-producer) range)
  (let ((node (hel-org-tree-producer-root producer)))
    (-let [(begin . end) (hel-node-bounds producer node)]
      (when (<= begin (car range) (cdr range) end)
        (while-let ((child
                     (->> (hel-node-children producer node)
                          (-first
                           (lambda (child)
                             (-let [(begin . end) (hel-node-bounds producer child)]
                               (<= begin (car range) (cdr range) end)))))))
          (setq node child))
        node))))

(cl-defmethod hel-node-bounds ((_producer hel-org-tree-producer) node)
  (cons (org-element-begin node) (org-element-end node)))

(cl-defmethod hel-node-parent ((_producer hel-org-tree-producer) node)
  (let ((parent (org-element-parent node)))
    (while (org-element-type-p parent 'section)
      (setq parent (org-element-parent parent)))
    parent))

(cl-defmethod hel-node-children ((_producer hel-org-tree-producer) node)
  (->> (org-element-contents node)
       (-mapcat (lambda (child)
                  (if (org-element-type-p child 'section)
                      (org-element-contents child)
                    (list child))))))

(cl-defmethod hel-node-sibling ((producer hel-org-tree-producer) node dir)
  (when-let* ((parent (hel-node-parent producer node))
              (siblings (hel-node-children producer parent))
              (index (->> siblings
                          (-find-index (-partial #'eq node))))
              (target (+ index dir))
              ((<= 0 target)))
    (nth target siblings)))

(cl-defmethod hel-node-enclosing ((producer hel-org-tree-producer) pos)
  (let ((node (hel-node-on producer (hel-char-range pos))))
    (while (and node
                (not (-let [(begin . end) (hel-node-bounds producer node)]
                       (< begin pos end))))
      (setq node (hel-node-parent producer node)))
    node))

;;; Text-objects

(defun hel-org--sentence-motion (count)
  "Move COUNT Org sentences, backward when COUNT is negative.
Return the signed number of steps that could not be made."
  (hel-motion-loop (dir count)
    (ignore-errors
      (if (< 0 dir)
          (org-forward-sentence)
        (org-backward-sentence)))))

(let ((producer (hel-motion-producer--create
                 :function #'hel-org--sentence-motion)))
  (defun hel-org-sentence-source (_pos)
    "Return the Org sentence producer when POS is in an Org buffer."
    (when (derived-mode-p 'org-mode)
      producer)))

(->> (get 'sentence 'hel-thing-sources)
     (cl-pushnew #'hel-org-sentence-source))

;;; Surround

(defun hel-org-surround-settings ()
  "Teach the Hel pair commands the emphasis markers of Org."
  (setq-local hel-surround-alist (copy-alist hel-surround-alist))
  (dolist (char `(?= ?~ ?/ ?* ?_ ?+))
    (setf (alist-get char hel-surround-alist)
          (-> (alist-get char hel-surround-alist)
              (copy-sequence)
              (plist-put :source (-const (hel-org-pair-producer-create char)))))))

(cl-defstruct (hel-org-pair-producer
               (:constructor hel-org-pair-producer-create (char))
               (:copier nil))
  "Find pairs of matching Org emphasis or verbatim markers."
  (char nil :documentation "The Org markup character to match."))

(cl-defmethod hel-surround-pair-on ((producer hel-org-pair-producer) range)
  (save-excursion
    (save-match-data
      (goto-char (car range))
      (let* ((char (hel-org-pair-producer-char producer))
             (regexp (if (memq char '(?= ?~))
                         org-verbatim-re
                       org-emph-re)))
        (when (and (hel-nonempty-range-p range)
                   (org-in-regexp regexp 2)
                   (eq (char-after (match-beginning 2))
                       char))
          (let ((pair (hel-surround-pair-create (match-beginning 2)
                                                (match-beginning 4)
                                                (match-end 4)
                                                (match-end 2))))
            (when (hel-range-strictly-inside-p
                   range (hel-surround-pair-outer-bounds pair))
              pair)))))))

;;; .
(provide 'hel-org)
;;; hel-org.el ends here
