local R = RerollSurplus.UI

local function find_reroll_button(node, index, parent)
  if type(node) ~= 'table' or type(node.nodes) ~= 'table' or not next(node.nodes) then return end

  local config = node.config
  if config.button == 'reroll_shop' or config.func == 'can_reroll' then
    return node, index, parent
  end

  for i, sub_node in ipairs(node.nodes) do
    local n, k, p = find_reroll_button(sub_node, i, node)
    if n and k then return n, k, p end
  end
end

local modified_reroll_button = function(reroll_node)
  local mod_sprite = Sprite(0, 0, 1, 1, SMODS.get_atlas('Surplus_modicon'))
  local surplus_button = R.Col(
    {
      reroll_surplus_prompt_button = true,
      padding = 0.0,
      button = 'surplus_open_targeting_window',
      hover = true,
      shadow = true,
    },
    {
      {
        n = G.UIT.O,
        config = {
          object = mod_sprite,
          align = 'cm',
          w = 0.8,
          h = 0.8,
        },
      }
    }
  )
  return R.Row(
    {
      minw = 2.8,
      maxw = 2.8,
      padding = 0.0,
      r = 0.15,
      colour = G.C.DYN_UI.BOSS_MAIN,
      outline = 0.5,
      outline_colour = darken(G.C.GREEN, 0.5),
      hover = true,
      shadow = true
    },
    {
      R.Col({ align = 'cl', minw = 1.4, padding = 0.0 }, { reroll_node }),
      R.Col({ }, { surplus_button }),
    }
  )
end

local function modify_reroll_button(reroll_node, index, parent)
  reroll_node.config.minw = 2
  reroll_node.config.maxw = 2
  reroll_node.config.id = 'surplus_reroll_button'
  local new_node = modified_reroll_button(reroll_node)
  parent.nodes[index] = new_node

  RerollSurplus.reroll_button_modified = true
end

RerollSurplus.Hook("around", G.UIDEF, "shop", function(G_UIDEF_SHOP, ...)
  local shop = G_UIDEF_SHOP()
  if RerollSurplus.config.change_reroll_button then
    local reroll, index, parent = find_reroll_button(shop, 1)
    if reroll and index and parent then modify_reroll_button(reroll, index, parent) end
  end
  return shop
end)

RerollSurplus.Hook('before', UIElement, 'hover', function(self)
  if self.config and self.config.reroll_surplus_prompt_button then
    local mod_sprite = self.children[1] and self.children[1].config.object
    mod_sprite:define_draw_steps({
      { shader = 'dissolve', shadow_height = 0.05 },
      { shader = 'dissolve' },
      { shader = 'dissolve', shadow_height = 0, tilt_shadow = 0.5 }
    })
  end
end)

RerollSurplus.Hook('before', UIElement, 'stop_hover', function(self)
  if self.config and self.config.reroll_surplus_prompt_button then
    local mod_sprite = self.children[1] and self.children[1].config.object
    mod_sprite:define_draw_steps({
      { shader = 'dissolve', shadow_height = 0.05 },
      { shader = 'dissolve' },
    })
  end
end)

RerollSurplus.Hook('after', G.FUNCS, 'can_reroll', function(e)
  if RerollSurplus.reroll_button_modified then
    local container = e.parent.parent
    if e.config.button ~= 'reroll_shop' then
      container.config.outline_colour = darken(G.C.UI.BACKGROUND_INACTIVE, 0.5)
    else
      container.config.outline_colour = darken(G.C.GREEN, 0.5)
    end
  end
end)

RerollSurplus.Hook('after', G.FUNCS, 'reroll_shop', function(e)
  if RerollSurplus.reroll_button_modified and e then
    RerollSurplus.defer(function()
      if not e.config.button then
        local ba = G.GAME.bankrupt_at
        G.GAME.bankrupt_at = -G.GAME.dollars - G.GAME.current_round.reroll_cost
        RerollSurplus.defer(function()
          G.GAME.bankrupt_at = ba
        end, { delay = 0.1, blockable = true, timer = "REAL" })
      end
    end, { delay = 0.2, blockable = true, timer = "REAL" })
  end
end)