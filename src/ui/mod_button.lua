local R = RerollSurplus.UI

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

local function modified_reroll_button(reroll_node)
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

local function check_reroll_button()
  local reroll_parent = G.shop:get_UIE_by_ID('next_round_button').parent
  local reroll_button = find_reroll_button(reroll_parent, 2, nil, "children")
  if reroll_button then
    G.FUNCS.can_reroll(reroll_button)
    G.shop:recalculate()
  end
end

local function surplus_mod_reroll_text(e)
  local text1, text2, text3
  local text_parent = e.children and e.children[1].children
  if text_parent then
    text1 = text_parent[1].children and text_parent[1].children[1]
    text2 = text_parent[2].children and text_parent[2].children[1]
    text3 = text_parent[2].children and text_parent[2].children[2]
  end
  if e.config.button == 'surplus_noop' then
    for _, text in pairs({text1, text2, text3}) do
      if text then text.config.button_UIE = {config = {}} end
    end
  else
    for _, text in pairs({text1, text2, text3}) do
      if text then text.config.button_UIE = e end
    end
  end
end

function G.FUNCS.surplus_noop(e) end

RerollSurplus.Hook("around", G.UIDEF, "shop", function(G_UIDEF_SHOP, ...)
  local shop = G_UIDEF_SHOP()
  if RerollSurplus.config.change_reroll_button then
    local reroll, index, parent = find_reroll_button(shop, 1)
    if reroll and index and parent then modify_reroll_button(reroll, index, parent) end
    RerollSurplus.defer(check_reroll_button, {delay = 0.1})
  end
  return shop
end)

RerollSurplus.Hook('after', G.FUNCS, 'can_reroll', function(e)
  if RerollSurplus.reroll_button_modified then
    local container = e.parent and e.parent.parent
    if e.config.button ~= 'reroll_shop' and container then
      container.config.outline_colour = darken(G.C.UI.BACKGROUND_INACTIVE, 0.5)
      if not e.config.surplus_noop then e.config.button = 'surplus_noop' end
    elseif container then
      container.config.outline_colour = darken(G.C.GREEN, 0.5)
    end
    surplus_mod_reroll_text(e)
  end
end)

RerollSurplus.Hook('before', UIElement, 'hover', function(self)
  if self.config and self.config.button == 'surplus_noop' then
    self.config.surplus_noop = true
    self.config.button = nil
  end
end)

RerollSurplus.Hook('before', UIElement, 'stop_hover', function(self)
  if self.config and self.config.surplus_noop then
    RerollSurplus.defer(function()
      self.config.surplus_noop = nil
      self.config.button = 'surplus_noop'
    end)
  end
end)

-- Mod sprite shadow on hover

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