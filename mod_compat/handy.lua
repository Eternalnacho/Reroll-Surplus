if Handy then
  ---@param it? "nodes" | "children"
  local function find_reroll_button(node, index, parent, it)
    if not it then it = "nodes" end
    if type(node) ~= 'table' or type(node[it]) ~= 'table' or not next(node[it]) then return end

    local config = node.config
    if config.button == 'reroll_shop' or config.func == 'can_reroll' then
      return node, index, parent
    end

    for i, sub_node in ipairs(node[it]) do
      local n, k, p = find_reroll_button(sub_node, i, node, it)
      if n and k then return n, k, p end
    end
  end

  -- these functions are the same, but allows the reroll button to be in a variable location
  local reroll_keybind = Handy.controls.dictionary["regular_keybinds_reroll_shop"]
  reroll_keybind.can_execute = function(self, ctx, args)
    return not Handy.regular_keybinds.shop_reroll_blocker
      and Handy.regular_keybinds.shop_loaded
      and G.STATE == G.STATES.SHOP
      and Handy.controls.can_execute_control(self, ctx, args)
      and Handy.fake_events.check_button(function()
        local reroll_parent = G.shop:get_UIE_by_ID('next_round_button').parent
        return find_reroll_button(reroll_parent, 2, nil, "children")
      end, { visible = true, require_exact_func = "can_reroll" })
  end

  reroll_keybind.execute = function(self, ctx, args)
    Handy.regular_keybinds.shop_reroll_blocker = true
    Handy.fake_events.execute_button(function()
      local reroll_parent = G.shop:get_UIE_by_ID('next_round_button').parent
      return find_reroll_button(reroll_parent, 2, nil, "children")
    end)
    RerollSurplus.defer(function()
      Handy.regular_keybinds.shop_reroll_blocker = false
      return true
    end, { no_delete = true, blocking = false })
    return true
  end
end