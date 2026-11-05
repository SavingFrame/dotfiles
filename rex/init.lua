-- Linux-side popup action. The Mac's local binding forwards to this action.
rex.action{
  name = "session_picker",
  title = "Switch Session or Folder",
  description = "Search running Rex sessions, directory history, and folders",
  run = function(ctx)
    if not ctx.session_id or not ctx.client_id then
      error("Open the session picker from a connected Rex client", 0)
    end
    local view, err = rex.session.view{}
    if not view then error(err, 0) end
    -- Repeated Ctrl+F must not stack popups.
    for _, window in ipairs(view.windows or {}) do
      for _, layer in ipairs(window.layers or {}) do
        for _, block in ipairs(layer.blocks or {}) do
          if block.label == "Rex Session Picker" then
            if ctx.block_id == block.block_id then
              -- Ctrl+F inside fzf selects directory search instead of opening another popup.
              local sent, send_err = rex.call("com.superlogical.terminal.write", {
                session_id = ctx.session_id, block_id = block.block_id,
                args = {data = "\006"},
              })
              if not sent then error(send_err, 0) end
            else
              rex.session.focus_block{block_id = block.block_id}
            end
            return
          end
        end
      end
    end
    local result, layer_err = rex.session.new_layer{
      bounds = {0.20, 0.175, 0.60, 0.65},
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        label = "Rex Session Picker",
        options = {
          shell = "none",
          cwd = os.getenv("HOME"),
          command = {
            "/bin/bash", os.getenv("HOME") .. "/.config/rex/session-picker.sh",
            ctx.client_id, ctx.session_id,
          },
        },
      },
    }
    if not result then error(layer_err, 0) end
  end,
}

rex.bind("ctrl+f", "session_picker")
