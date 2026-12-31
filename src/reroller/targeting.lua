local R = RerollSurplus.UI
local util = RerollSurplus.utils

RerollSurplus.collection_targets = {}
-- thank you Overstock and god bless you
local function can_reroll_into(card_key)
  if G.STATE ~= G.STATES.SHOP then return end
  if G.GAME.banned_keys and G.GAME.banned_keys[card_key] then return false end

  local center = G.P_CENTERS[card_key]
  if not center then return false end

  -- Handle pool flags
  if center.yes_pool_flag and (not G.GAME.pool_flags or not G.GAME.pool_flags[center.yes_pool_flag]) then return false end
  if center.no_pool_flag and (G.GAME.pool_flags and G.GAME.pool_flags[center.no_pool_flag]) then return false end

  if center.set == 'Edition' and not center.in_shop then return false end
  if center.in_pool and type(center.in_pool) == "function" and not center:in_pool() then return false end
  if center.hidden then return false end

  local banned_types = {
    Enhanced = true,
    Back = true,
    Booster = true,
    Voucher = true
  }
  -- This *should* work for modded consumeable types?
  for _, type in ipairs(SMODS.ConsumableType.obj_buffer) do
    if G.GAME[type:lower()..'_rate'] and G.GAME[type:lower()..'_rate'] <= 0 then
      banned_types[type] = true
    end
  end
  if G.GAME['playing_card_rate'] <= 0 then
    banned_types['Default'] = true
  end
  if banned_types[center.set] then
    return false
  end
  return true
end

function RerollSurplus.FUNCS.auto_reroll_button(target)
  if not RerollSurplus.Centers then RerollSurplus.FUNCS.process_centers() end

  if type(RerollSurplus.config.reroll_limit) ~= 'number' then
    RerollSurplus.config.reroll_limit = tonumber(RerollSurplus.config.reroll_limit) or 30
  end

  if target.config.reroll_surplus_prompt_button and not RerollSurplus.REROLL.in_search then
    if next(RerollSurplus.collection_targets) then
      if RerollSurplus.REROLL.result.AT then RerollSurplus.REROLL.result.AT:remove() end
      G.FUNCS.surplus_start_reroll()
    else
      G.FUNCS.surplus_open_targeting_window()
    end
  elseif not RerollSurplus.reroll_button_modified and target.config and target.config.button == 'reroll_shop' then
    G.FUNCS.surplus_open_targeting_window()
  end
end

function RerollSurplus.FUNCS.clear_targets(from_button)
  if next(RerollSurplus.collection_targets) and (SurplusInputManager.is_shift_held() or from_button == true) then
    RerollSurplus.collection_targets = {}
    if RerollSurplus.targeting then
      local def = RerollSurplus.UIDEF.reroll_targets_list("Current Targets:")
      RerollSurplus.UI.updateObject('surplus_targetsList', def)
    elseif G.STATE == G.STATES.SHOP and not G.SETTINGS.paused then
      if RerollSurplus.REROLL.result.AT then RerollSurplus.REROLL.result.AT:remove() end
      attention_text({
        text = localize("b_Surplus_targets_cleared"),
        scale = 0.7,
        hold = 2 * G.SPEEDFACTOR,
        align = 'cm',
        offset = { x = 0, y = -2.5 }, major = G.ROOM_ATTACH,
      })
    end
  end
end

-- Hook card clicks to add search targets
RerollSurplus.Hook("before", Card, "click", function(self)
  local is_targetable = self.area and self.area.config.collection and can_reroll_into(self.config.center_key)
                              and not util.contains(RerollSurplus.collection_targets, self.config.center_key)
  if is_targetable then
    table.insert(RerollSurplus.collection_targets, self.config.card_key or self.config.center_key)

    if RerollSurplus.targeting then
      local def = RerollSurplus.UIDEF.reroll_targets_list("Current Targets:")
      RerollSurplus.UI.updateObject('surplus_targetsList', def)
    end
  end
end)

-- Reroller controls
SurplusInputManager:add_listener({ 'right_click', 'right_stick' }, RerollSurplus.FUNCS.auto_reroll_button)
SurplusInputManager:add_listener({ 'double_click' }, RerollSurplus.FUNCS.clear_targets)


-- Search Funcs (I'm *very blatantly* ripping from TMJ here)
RerollSurplus.FUNCS.card_search_funcs = {
  search_funcs = {
    name_contains_str = function(center)
      local Search = RerollSurplus.ACTIVE_SEARCH
      return center.name and util.has_str(center.name, Search.query)
    end,
    mod_contains_str = function(center)
      local Search = RerollSurplus.ACTIVE_SEARCH
      return center.original_mod and center.original_mod.name and util.has_str(center.original_mod.name, Search.query)
          or util.has_str("vanilla", Search.query)
    end,
    set_contains_str = function(center)
      local Search = RerollSurplus.ACTIVE_SEARCH
      return center.set and util.has_str(center.set, Search.query)
    end,
    desc_contains_str = function(center)
      local Search = RerollSurplus.ACTIVE_SEARCH
      local description = G.localization.descriptions[center.set]
                      and G.localization.descriptions[center.set][center.key]
      if description then
        local name = description.name
        local name_cleaned = type(name) == "table" and util.tableToString(name, '') or name

        local text = description.text
        if type(text) == "table" then
          text = util.map_list(text, util.clean_loc_str)
          text = table.concat(text, '')
        elseif type(text) == "string" then
          text = util.clean_loc_str(text)
        end

        return name_cleaned and util.has_str(name_cleaned, Search.query)
            or text and util.has_str(text, Search.query)
      end
    end,
    str_contains_playing_card_key = function(center)
      local Search = RerollSurplus.ACTIVE_SEARCH
      return center.surplus_playing_card
        and (
            util.has_str(center.surplus_playing_card, Search.query)
         or util.has_str(center.name, Search.query)
        )
    end,
  },

  exclude_funcs = {
    is_valid_target = function(center)
      if center.surplus_filter_ex then center.surplus_filter_ex = nil; return true end
      if center.surplus_playing_card then return true end
      return can_reroll_into(center.key)
    end,
  },

  post_processing = {
    -- If searching for an exact set (i.e. "Planet"), show centers of the set first
    function(center) -- : set_matches_str
      local Search = RerollSurplus.ACTIVE_SEARCH
      return center.set and Search.query:lower() == center.set:lower()
    end,
    function(center) -- : orig_mod_matches_str
      local Search = RerollSurplus.ACTIVE_SEARCH
      return center.original_mod and center.original_mod.name and Search.query:lower() == center.original_mod.name:lower()
    end,
    function(center) -- : name_matches_str
      local Search = RerollSurplus.ACTIVE_SEARCH
      local description = G.localization.descriptions[center.set]
                      and G.localization.descriptions[center.set][center.key]
      if description then
        local name = description.name
        local name_cleaned = type(name) == "table" and util.tableToString(name, '') or name
        return Search.query:lower() == name_cleaned:lower()
      end
    end,
  }
}

RerollSurplus.blacklisted_pools = util.tableToHashset { "Joker", "Tag" }
RerollSurplus.blacklisted_sets = util.tableToHashset { "Stake", "Seal", "Back", "Sleeve", "Booster" }
function RerollSurplus.FUNCS.process_centers()
  RerollSurplus.Centers = {}
  local seen = {}
  --insert jokers first to be at the top of the list
  for _, center in pairs(G.P_CENTER_POOLS.Joker) do
    if not seen[center.key] then
      seen[center.key] = true
      table.insert(RerollSurplus.Centers, center)
    end
  end
  for poolName, pool in pairs(G.P_CENTER_POOLS) do
    if not RerollSurplus.blacklisted_pools[poolName] then
      for _, center in pairs(pool) do
        if not center.set or not RerollSurplus.blacklisted_sets[center.set] then
          if not seen[center.key] then
            seen[center.key] = true
            table.insert(RerollSurplus.Centers, center)
          end
        end
      end
    end
  end
end

RerollSurplus.FUNCS.process_query = function(Search, list)
  local res = {}
  if Search.query == '' then return list end
  for _, func in ipairs(RerollSurplus.FUNCS.card_search_funcs.post_processing) do
    for _, item in ipairs(list) do
      if func(item) then item.surplus_filter_ex = true; res[#res+1] = item end
    end
  end
  RerollSurplus.utils.for_each(list, function(item)
    if not util.contains(res, item) then res[#res+1] = item end
  end)
  return res
end