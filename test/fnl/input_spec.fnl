(local helpers (require :cb_helpers))

(local {: clear : eq : api} helpers)
(local exec-lua helpers.exec_lua)

(helpers.env)

(fn open-input [opts]
  (exec-lua (fn [opts]
              (set _G.submissions [])
              ((. (require :codeboomer.input) :open) (vim.tbl_extend :force
                                                                     opts
                                                                     {:on_submit #(table.insert _G.submissions
                                                                                                $1)})))
            opts))

(fn set-lines [win lines]
  (exec-lua (fn [win lines]
              (vim.api.nvim_buf_set_lines (vim.api.nvim_win_get_buf win) 0 -1
                                          false lines)) win lines))

(fn press [win keys]
  (exec-lua (fn [win keys]
              (vim.api.nvim_win_call win
                                     #(vim.api.nvim_feedkeys (vim.keycode keys)
                                                             :x false)))
            win keys))

(fn submissions []
  (exec-lua "return _G.submissions"))

;; run config.setup with only keybindings.input_submit, the way a user opts in
(fn configure-input-submit [lhs]
  (exec-lua (fn [lhs]
              ((. (require :codeboomer.config) :setup) {:keybindings {:input_submit lhs}}))
            lhs))

(describe :input
          (fn []
            (before_each (fn []
                           (clear)
                           (helpers.setup-codeboomer)))
            (it "does not submit on <CR> by default"
                (fn []
                  (let [win (open-input {})]
                    (set-lines win ["first line"])
                    (press win :<CR>)
                    (eq [] (submissions))
                    (eq true (api.nvim_win_is_valid win)))))
            (it "submits when the window is closed directly"
                (fn []
                  (let [win (open-input {})]
                    (set-lines win ["typed stuff"])
                    (api.nvim_win_close win true)
                    (eq [["typed stuff"]] (submissions)))))
            (it "seeds the buffer from prefill"
                (fn []
                  (let [win (open-input {:prefill "one\ntwo"})]
                    (api.nvim_win_close win true)
                    (eq [[:one :two]] (submissions)))))
            (it "leaves no windows behind"
                (fn []
                  (let [wins-before (length (api.nvim_list_wins))
                        win (open-input {})]
                    (api.nvim_win_close win true)
                    (eq wins-before (length (api.nvim_list_wins))))))
            (it "does not submit on <S-CR> when no submit key is configured"
                (fn []
                  (let [win (open-input {})]
                    (set-lines win ["typed stuff"])
                    (press win :<S-CR>)
                    (eq [] (submissions))
                    (eq true (api.nvim_win_is_valid win)))))
            (it "submits on the configured input_submit key"
                (fn []
                  (configure-input-submit :<S-CR>)
                  (let [win (open-input {})]
                    (set-lines win ["typed stuff"])
                    (press win :<S-CR>)
                    (eq [["typed stuff"]] (submissions))
                    (eq false (api.nvim_win_is_valid win)))))
            (it "keeps <CR> from submitting when input_submit is set"
                (fn []
                  (configure-input-submit :<S-CR>)
                  (let [win (open-input {})]
                    (set-lines win ["first line"])
                    (press win :<CR>)
                    (eq [] (submissions))
                    (eq true (api.nvim_win_is_valid win)))))
            (it "accepts a list of submit keys"
                (fn []
                  (configure-input-submit [:<S-CR> :<C-s>])
                  (let [win (open-input {})]
                    (set-lines win ["via ctrl-s"])
                    (press win :<C-s>)
                    (eq [["via ctrl-s"]] (submissions))
                    (eq false (api.nvim_win_is_valid win)))))
            (it "submits only once when the key closes the window"
                (fn []
                  (configure-input-submit :<S-CR>)
                  (let [win (open-input {})]
                    (set-lines win [:once])
                    (press win :<S-CR>)
                    (eq [[:once]] (submissions)))))
            (it "maps nothing when input_submit is false"
                (fn []
                  (configure-input-submit false)
                  (let [win (open-input {})]
                    (set-lines win ["typed stuff"])
                    (press win :<S-CR>)
                    (eq [] (submissions))
                    (eq true (api.nvim_win_is_valid win)))))
            (it "submits from visual mode too"
                (fn []
                  (configure-input-submit :<S-CR>)
                  (let [win (open-input {})]
                    (set-lines win ["selected text"])
                    ;; one feedkeys: visual mode does not outlive the call
                    (press win :v<S-CR>)
                    (eq [["selected text"]] (submissions))
                    (eq false (api.nvim_win_is_valid win)))))))
