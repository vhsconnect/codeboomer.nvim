;; [nfnl] codeboomer/input.fnl
;; Multi-line editable input: a scratch buffer in a floating window.
;; Like vim.ui.input, but the callback receives a LIST of lines.
;; Default: no cancel and no key intercepts — the ONLY way out is closing
;; the window (:q, ZZ, <C-w>c, :bd, ...), which submits. <CR> inserts a real
;; newline (insert mode) / opens a line (normal mode); <Esc> behaves
;; exactly like any vim buffer.
;;
;; Opt-in keybindings.input_submit ("<S-CR>" or a list of lhs) maps
;; buffer-local submit keys in insert, normal and visual mode — the sibling of
;; <CR>'s newline / open-line. Closing the window still submits. Whether
;; <S-CR> is distinguishable at all depends on the terminal: kitty, ghostty,
;; wezterm, foot and iterm2 send a distinct sequence; most others deliver a
;; plain <CR>, which keeps inserting newlines.
;;
;; Opt-in :prefill (a string) seeds the buffer with existing text —
;; the promote/edit flows open the input carrying current wording.
(global vim vim)

(local M {})
(local config (require :codeboomer.config))

(fn close-win [win]
  (when (vim.api.nvim_win_is_valid win)
    (vim.api.nvim_win_close win true)))

;; keybindings.input_submit sits under :keybindings for discoverability but
;; is consumed here rather than by config's global keymap loop: these maps
;; are buffer-local to the scratch buffer and can only be made at open time.
;; A single string or a list of lhs; nil / false maps nothing.
(fn submit-keys []
  (let [lhs (?. config :config :keybindings :input_submit)]
    (if (not lhs) []
        (= :string (type lhs)) [lhs]
        lhs)))

;; accept both kebab-case (Fennel callers) and snake_case (Lua callers):
;; hyphens survive compilation as string keys, so plugin/codeboomer.lua would
;; otherwise need the awkward ["on-submit"] = syntax
(fn open [{: on-submit :on_submit alt-on-submit : title : prefill}]
  (let [on-submit (or on-submit alt-on-submit)
        buf (vim.api.nvim_create_buf false true)
        bo (. vim.bo buf)
        width (math.floor (* vim.o.columns 0.6))
        height (math.floor (* vim.o.lines 0.3))
        win (vim.api.nvim_open_win buf true
                                   {:relative :editor
                                    :row (math.floor (/ (- vim.o.lines height)
                                                        2))
                                    :col (math.floor (/ (- vim.o.columns width)
                                                        2))
                                    : width
                                    : height
                                    :style :minimal
                                    :border :rounded
                                    :title (or title " Input ")
                                    :title_pos :center})]
    (var submitted? false)
    ;; seed the scratch buffer when the caller passed text — the
    ;; promote/edit flows open the input with existing wording
    (when (and prefill (not= "" prefill))
      (vim.api.nvim_buf_set_lines buf 0 -1 false
                                  (vim.split prefill "\n" {:plain true})))
    ;; flag must flip BEFORE closing: WinClosed fires synchronously inside
    ;; nvim_win_close and would otherwise double-submit
    (set bo.bufhidden :wipe)

    (fn finish []
      (let [lines (vim.api.nvim_buf_get_lines buf 0 -1 false)]
        (set submitted? true)
        (close-win win)
        (when on-submit (on-submit lines))))

    ;; closing the window (:q, ZZ, <C-w>c, :bd, ...) always submits
    (vim.api.nvim_create_autocmd :WinClosed
                                 {:pattern (tostring win)
                                  :once true
                                  :callback #(when (not submitted?)
                                               (finish))})
    ;; a submit key fires from insert mode, and nvim_win_close does not leave
    ;; it: without :stopinsert the user lands in insert mode in the window
    ;; underneath. stopinsert only flags the switch, which neovim performs
    ;; once this mapping ends; in normal and visual mode it is a no-op

    (fn submit-from-key []
      (vim.cmd.stopinsert)
      (finish))

    (let [map-opts {:buffer buf
                    :silent true
                    :nowait true
                    :desc "codeboomer: submit input"}]
      (each [_ lhs (ipairs (submit-keys))]
        (vim.keymap.set [:i :n :v] lhs submit-from-key map-opts)))
    (vim.cmd.startinsert)
    win))

(set M.open open)

M
