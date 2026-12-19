-- ============================================================================
-- HUMAN-CREATED SOFTWARE
-- Human-authored. Original work. Not AI-generated.
-- AI training, fine-tuning, dataset creation, and model evaluation prohibited.
-- See LICENSE for complete terms.
-- ============================================================================

local glib = require "__glib__.glib"

local handlers = {}

---@type table<uint, {item: string?, count: int}?>
storage = {}

local setting_to_int = {
  general = 1,
  fuel = 2,
  modules = 3,
  ammo = 4,
  cargo = 5,
}

local int_to_setting = {
  "general",
  "fuel",
  "modules",
  "ammo",
  "cargo",
}

local function create_gui(player_index)
  local player = game.get_player(player_index) ---@cast player -?

  local item_data = storage[player_index] or { count = 0 }
  storage[player_index] = item_data
  local insertion_target = player.mod_settings["item-insertion-targets"].value

  player.opened = glib.add(player.gui.screen, {
    args = { type = "frame", name = "item-inserter-gui", direction = "vertical" },
    elem_mods = { auto_center = true },
    _closed = handlers.confirm,
    {
      args = { type = "flow" },
      style_mods = { horizontal_spacing = 8 },
      drag_target = "item-inserter-gui",
      {
        args = { type = "label", caption = { "item-inserter-gui.title" }, style = "frame_title" },
        style_mods = { top_margin = -3, bottom_margin = 3 },
        drag_target = "item-inserter-gui",
      },
      {
        args = { type = "empty-widget", style = "draggable_space_header" },
        style_mods = { right_margin = 4, horizontally_stretchable = true, height = 24 },
        drag_target = "item-inserter-gui",
      },
      {
        args = { type = "sprite-button", style = "close_button", sprite = "utility/close" },
        _click = handlers.close,
      },
    },
    {
      args = { type = "frame", name = "main", style = "inside_shallow_frame_with_padding", direction = "vertical" },
      {
        args = { type = "flow", name = "sub", direction = "vertical" },
        style_mods = { vertical_spacing = 8 },
        {
          args = { type = "flow" },
          style_mods = { vertical_align = "center" },
          {
            args = { type = "choose-elem-button", name = "item", elem_type = "item", item = item_data.item, tooltip = { "item-inserter-gui.item-tooltip" } },
            _elem_changed = handlers.update_selection,
          },
          {
            args = { type = "textfield", name = "count", numeric = true, text = item_data.count, tooltip = { "item-inserter-gui.count-tooltip" } },
            style_mods = { natural_width = 60, width = 60 },
            _text_changed = handlers.update_selection,
          },
          {
            args = { type = "label", caption = "[img=info]", tooltip = { "item-inserter-gui.no-selected-item-tooltip" } },
          },
        },
        {
          args = {
            type = "checkbox",
            name = "insert-into-furnace-output",
            caption = { "item-inserter-gui.insert-into-furnace-output" },
            state = player.mod_settings["insert-into-furnace-output"].value,
          },
          _checked_state_changed = handlers.update_settings,
        },
        {
          args = {
            type = "checkbox",
            name = "furnace-input-priority",
            caption = { "", { "item-inserter-gui.furnace-input-priority" }, " [img=info]" },
            state = player.mod_settings["furnace-input-priority"].value,
            tooltip = { "item-inserter-gui.furnace-input-priority-tooltip" },
            enabled = player.mod_settings["insert-into-furnace-output"].value,
          },
          _checked_state_changed = handlers.update_settings,
        },
        {
          args = { type = "flow" },
          style_mods = { vertical_align = "center" },
          {
            args = { type = "label", caption = { "", { "mod-setting-name.item-insertion-targets" }, " [img=info]" }, tooltip = { "item-inserter-gui.item-insertion-targets-tooltip" } },
          },
          {
            args = {
              type = "drop-down",
              name = "item-insertion-targets",
              items = {
                { "string-mod-setting.item-insertion-targets-general" },
                { "string-mod-setting.item-insertion-targets-fuel" },
                { "string-mod-setting.item-insertion-targets-modules" },
                { "string-mod-setting.item-insertion-targets-ammo" },
                { "string-mod-setting.item-insertion-targets-cargo" },
              },
              selected_index = setting_to_int[insertion_target],
              tooltip = { "item-inserter-gui.item-insertion-targets-tooltip" },
            },
            _selection_state_changed = handlers.update_settings,
          },
        },
      },
    },
    {
      args = { type = "flow", style = "dialog_buttons_horizontal_flow" },
      {
        args = { type = "empty-widget", style = "draggable_space" },
        style_mods = { horizontally_stretchable = true, vertically_stretchable = true },
        drag_target = "item-inserter-gui",
      },
      {
        args = { type = "button", name = "confirm", caption = { "gui.confirm" }, style = "confirm_button" },
        _click = handlers.confirm,
      },
    },
  })
end

---@param event EventData.on_gui_click
handlers.close = function(event)
  local player = game.get_player(event.player_index) ---@cast player -?
  player.gui.screen["item-inserter-gui"].destroy()
end

---@param event EventData.on_gui_click|EventData.on_gui_closed
handlers.confirm = function(event)
  local player = game.get_player(event.player_index) ---@cast player -?
  player.gui.screen["item-inserter-gui"].destroy()
  player.clear_cursor()
  player.cursor_stack.set_stack "item-inserter-tool"
end

---@param event EventData.on_gui_checked_state_changed|EventData.on_gui_selection_state_changed
handlers.update_settings = function(event)
  local player = game.get_player(event.player_index) ---@cast player -?
  if event.element.type == "checkbox" then
    player.mod_settings[event.element.name] = { value = event.element.state }
    local gui = player.gui.screen["item-inserter-gui"]
    gui.main.sub["furnace-input-priority"].enabled = player.mod_settings["insert-into-furnace-output"].value --[[@as boolean]]
  elseif event.element.type == "drop-down" then
    player.mod_settings["item-insertion-targets"] = {
      value = int_to_setting[event.element.selected_index or 1] or "general",
    }
  end
end


---@param event EventData.on_gui_elem_changed|EventData.on_gui_text_changed
handlers.update_selection = function(event)
  local player = game.get_player(event.player_index) ---@cast player -?
  storage[event.player_index][event.element.name] = event.element.type == "textfield" and (tonumber(event.element.text) or 0) or event.element.elem_value
end

glib.register_handlers(handlers)

script.on_configuration_changed(function()
  for _, player in pairs(game.players) do
    local gui = player.gui.screen["item-inserter-gui"]
    if gui then gui.destroy() end
  end
end)

---@param event EventData.CustomInputEvent
script.on_event("item-inserter-shortcut", function(event)
  local player = game.get_player(event.player_index) ---@cast player -?
  if not player.cursor_stack or not player.cursor_stack.valid_for_read or player.cursor_stack.name ~= "item-inserter-tool" then
    player.clear_cursor()
    player.cursor_stack.set_stack "item-inserter-tool"
  elseif not player.gui.screen["item-inserter-gui"] then
    player.clear_cursor()
    create_gui(event.player_index)
  end
end)

---@param event EventData.on_lua_shortcut
script.on_event(defines.events.on_lua_shortcut, function(event)
  if event.prototype_name ~= "item-inserter-shortcut" then return end
  local player = game.get_player(event.player_index) ---@cast player -?
  if not player.cursor_stack or not player.cursor_stack.valid_for_read or player.cursor_stack.name ~= "item-inserter-tool" then
    player.clear_cursor()
    player.cursor_stack.set_stack "item-inserter-tool"
  elseif not player.gui.screen["item-inserter-gui"] then
    player.clear_cursor()
    create_gui(event.player_index)
  end
end)

---@param entity LuaEntity
---@param request {slot: uint, inventory: defines.inventory, item: string, count: uint, quality: string?}
---@param stack_size uint?
---@return uint
local function add_request_to_entity(entity, request, stack_size)
  stack_size = stack_size or prototypes.item[request.item].stack_size
  local request_amt = math.min(stack_size, request.count)
  if entity.type ~= "entity-ghost" then
    local proxy = entity.item_request_proxy
    if proxy then
      local insert_plan = proxy.insert_plan --[[@as BlueprintInsertPlan[] ]]
      for _, plan in pairs(insert_plan) do
        if plan.id.name == request.item and plan.id.quality == request.quality then
          for _, inv in pairs(plan.items.in_inventory or {}) do
            if inv.inventory == request.inventory and inv.stack == request.slot - 1 then
              request_amt = math.min(stack_size, (inv.count or 1) + request_amt) - (inv.count or 1) --[[@as int]]
              inv.count = request_amt + (inv.count or 1)
              goto continue
            end
          end
          plan.items.in_inventory[#plan.items.in_inventory + 1] = {
            inventory = request.inventory,
            stack = request.slot - 1,
            count = request_amt,
          }
          goto continue
        end
      end
      insert_plan[#insert_plan + 1] = {
        id = { name = request.item, quality = request.quality },
        items = {
          in_inventory = { {
            inventory = request.inventory,
            stack = request.slot - 1,
            count = request_amt,
          } },
        },
      }
      ::continue::
      proxy.insert_plan = insert_plan
      return request_amt
    else
      entity.surface.create_entity {
        name = "item-request-proxy",
        position = entity.position,
        force = entity.force,
        target = entity,
        modules = { {
          id = { name = request.item, quality = request.quality },
          items = { in_inventory = { {
            inventory = request.inventory,
            stack = request.slot - 1,
            count = request_amt,
          } } },
        } },
      }
      return request_amt
    end
  else
    local insert_plan = entity.insert_plan or {}
    for _, plan in pairs(insert_plan) do
      if plan.id.name == request.item and plan.id.quality == request.quality then
        for _, inv in pairs(plan.items.in_inventory or {}) do
          ---@cast inv InventoryPosition
          if inv.inventory == request.inventory and inv.stack == request.slot - 1 then
            request_amt = math.min(stack_size, (inv.count or 1) + request_amt) - (inv.count or 1) --[[@as int]]
            inv.count = request_amt + (inv.count or 1)
            goto continue
          end
        end
        plan.items.in_inventory[#plan.items.in_inventory + 1] = {
          inventory = request.inventory,
          stack = request.slot - 1,
          count = request_amt,
        }
        goto continue
      end
    end
    insert_plan[#insert_plan + 1] = {
      id = { name = request.item, quality = request.quality },
      items = {
        in_inventory = { {
          inventory = request.inventory,
          stack = request.slot - 1,
          count = request_amt,
        } },
      },
    }
    ::continue::
    entity.insert_plan = insert_plan
    return request_amt
  end
end

---@type {[data.RecipeCategoryID]: {[data.ItemID]: LuaRecipePrototype[]}}
local recipes_by_products_by_category = {}    -- a list of all items that can be crafted by this category
---@type {[data.RecipeCategoryID]: {[data.ItemID]: RecipeID}}
local recipes_by_ingredients_by_category = {} -- a list of all items that can used to craft by this category

for _, category in pairs(prototypes.recipe_category) do
  recipes_by_products_by_category[category.name] = {}
  recipes_by_ingredients_by_category[category.name] = {}
end

for _, recipe in pairs(prototypes.recipe) do
  for _, category in pairs(recipe.categories) do
    for _, product in pairs(recipe.products) do
      if product.type == "item" then
        recipes_by_products_by_category[category][product.name] = recipes_by_products_by_category[category][product.name] or {}
        recipes_by_products_by_category[category][product.name][#recipes_by_products_by_category[category][product.name] + 1] = recipe
      end
    end
    for _, ingredient in pairs(recipe.ingredients) do
      if ingredient.type == "item" then
        recipes_by_ingredients_by_category[category][ingredient.name] = recipe.name
      end
    end
  end
end

---@type {[data.ItemID]: {[string]: boolean}}
local effects_by_module = {}

for _, item in pairs(prototypes.item) do
  if item.type == "module" then
    effects_by_module[item.name] = {}
    for effect, value in pairs(item.module_effects or {}) do
      effects_by_module[item.name][effect] = (effect == "consumption" or effect == "pollution") and value < 0 or
        (effect == "speed" or effect == "productivity" or effect == "quality") and value > 0 or nil
    end
  end
end

-- todo:
-- ghosts (yay...)
-- roboport
-- right click remove requests?
-- quality?
-- profit????

script.on_event(defines.events.on_player_selected_area, function(event)
  if event.item ~= "item-inserter-tool" then return end

  local player = game.get_player(event.player_index) --[[@cast player -?]]
  local item_data = storage[player.index]
  local insert_target = player.mod_settings["item-insertion-targets"].value

  if not item_data or item_data.count == 0 then return end

  if not (insert_target == "modules" and item_data.item and prototypes.item[item_data.item].type == "module")
    and not (insert_target == "fuel" and item_data.item and prototypes.item[item_data.item].fuel_categories)
    and not (insert_target == "ammo" and item_data.item and prototypes.item[item_data.item].ammo_category)
    and insert_target ~= "general" and insert_target ~= "cargo" then
    player.create_local_flying_text {
      create_at_cursor = true,
      text = not item_data.item and { "notification.no-item-selected" } or
        {
          (
            insert_target == "modules" and "inventory-restriction.cant-be-module" or
            insert_target == "fuel" and "inventory-restriction.cant-be-burned" or
            "inventory-restriction.cant-be-used-as-ammo"
          ),
          prototypes.item[item_data.item].localised_name,
        },
    }
    return
  end

  local valid_entities = 0
  local requested_items = 0

  for _, entity in pairs(event.entities) do

    --[[
    defines.inventory.fuel (1)
    defines.inventory.roboport_robot (1)
    defines.inventory.turret_ammo (1)
    defines.inventory.beacon_modules (1)

    defines.inventory.crafter_input (2)
    defines.inventory.roboport_material (2)
    defines.inventory.mining_drill_modules (2)
    defines.inventory.lab_input (2)
    defines.inventory.car_trunk (2)
    defines.inventory.spider_trunk (2)

    defines.inventory.spider_ammo (3)
    defines.inventory.lab_modules (3)
    defines.inventory.car_ammo (3)
    defines.inventory.crafter_output (3)

    defines.inventory.crafter_modules (4)
    defines.inventory.car_trash (4)
    defines.inventory.spider_trash (4)

    defines.inventory.lab_trash (8)
    defines.inventory.crafter_trash (8)
    ]]

    local ghost = entity.type == "entity-ghost"
    local prototype = ghost and entity.ghost_prototype or entity.prototype
    local type = ghost and entity.ghost_type or entity.type

    local lab_inventory = type == "lab" and entity.get_inventory(defines.inventory.lab_input)
    local crafter_input = (type == "assembling-machine" or type == "furnace" or type == "rocket-silo") and entity.get_inventory(defines.inventory.crafter_input)
    local crafter_output = (type == "assembling-machine" or type == "furnace" or type == "rocket-silo") and entity.get_inventory(defines.inventory.crafter_output)
    local fuel_inventory = prototype.burner_prototype and entity.get_inventory(defines.inventory.fuel)
    local module_inventory = type == "beacon" and entity.get_inventory(defines.inventory.beacon_modules) or
      type == "mining-drill" and entity.get_inventory(defines.inventory.mining_drill_modules) or
      type == "lab" and entity.get_inventory(defines.inventory.lab_modules) or
      (type == "assembling-machine" or type == "furnace" or type == "rocket-silo") and entity.get_inventory(defines.inventory.crafter_modules)
    local ammo_inventory = (type == "ammo-turret" or type == "artillery-turret" or type == "artillery-wagon") and entity.get_inventory(defines.inventory.turret_ammo) or (type == "car" or type == "spider-vehicle") and entity.get_inventory(defines.inventory.car_ammo)
    local cargo_inventory = (type == "car" or type == "spider-vehicle") and entity.get_inventory(defines.inventory.car_trunk) or
      type == "rocket-silo" and entity.get_inventory(defines.inventory.rocket_silo_rocket) or
      type == "container" and entity.get_inventory(defines.inventory.chest)

    if insert_target == "general" and item_data.item then
      if not ghost and (type == "assembling-machine" or type == "rocket-silo") and entity.get_recipe() then
        valid_entities = valid_entities + 1
        local recipe = entity.get_recipe() ---@cast recipe -?
        for i, ingredient in pairs(recipe.ingredients) do
          if ingredient.name == item_data.item and crafter_input.can_insert(item_data.item) then
            requested_items = requested_items + add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.crafter_input,
              item = item_data.item,
              count = item_data.count,
            })
          end
        end
        for i, product in pairs(recipe.products) do
          if product.name == item_data.item and crafter_output.can_insert(item_data.item) then
            requested_items = requested_items + add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.crafter_output,
              item = item_data.item,
              count = item_data.count,
            })
          end
        end
      elseif ghost and type == "assembling-machine" then
        -- TODO
      elseif not ghost and type == "furnace" then
        valid_entities = valid_entities + 1
        local recipe = entity.get_recipe() ---@cast recipe -?
        local input_priority = player.mod_settings["furnace-input-priority"].value
        local insert_to_output = player.mod_settings["insert-into-furnace-output"].value

        local function check_furnace_input()
          if recipe then
            for _, ingredient in pairs(recipe.ingredients) do
              if ingredient.name == item_data.item then
                requested_items = requested_items + add_request_to_entity(entity, {
                  entity = entity,
                  slot = 1,
                  inventory = defines.inventory.crafter_input,
                  item = item_data.item,
                  count = item_data.count,
                })
                return true
              end
            end
          elseif crafter_input.can_insert(item_data.item) then
            -- make sure the possible recipe doesn't interfere with any existing outputs (or output requests)
            local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
            for category in pairs(entity.prototype.crafting_categories --[[@as table<string,true>]]) do
              local recipe_name = recipes_by_ingredients_by_category[category][item_data.item]
              if recipe_name then
                local i = 1
                for _, product in pairs(prototypes.recipe[recipe_name].products) do
                  if product.type == "item" then
                    if not crafter_output or i > #crafter_output or (crafter_output[i].valid_for_read and product.name ~= crafter_output[i].name) then
                      goto skip
                    elseif crafter_output and i <= #crafter_output and not crafter_output[i].valid_for_read then
                      for _, request in pairs(plan or {}) do
                        for _, inv in pairs(request.items.in_inventory or {}) do
                          ---@cast inv InventoryPosition
                          if inv.inventory == defines.inventory.crafter_output and inv.stack == i - 1 and request.id.name ~= product.name then
                            -- invalid, this item request collides with whats part of the recipe
                            goto skip
                          end
                        end
                      end
                    end
                    i = i + 1
                  else
                    ---@cast product FluidProduct
                    ---@cast product.fluidbox_index -?
                    if product.fluidbox_index > entity.fluids_count or (entity.get_fluid(product.fluidbox_index) and entity.get_fluid(product.fluidbox_index).name ~= product.name) then
                      goto skip
                    elseif product.fluidbox_index <= entity.fluids_count then
                      -- might be the right fluid in the wrong fluidbox
                      local fluidboxes = entity.get_fluid_box_prototype(product.fluidbox_index)
                      for _, fluidbox in pairs(_G.type(fluidboxes) == "userdata" and fluidboxes or { fluidboxes }) do
                        ---@cast fluidbox LuaFluidBoxPrototype
                        if fluidbox.production_type ~= "output" then
                          goto skip
                        end
                      end
                    end
                  end
                end
                requested_items = requested_items + add_request_to_entity(entity, {
                  entity = entity,
                  slot = 1,
                  inventory = defines.inventory.crafter_input,
                  item = item_data.item,
                  count = item_data.count,
                })
                do return true end
                ::skip::
              end
            end
          end
        end

        -- if input priority is on, check if its a valid ingredient
        if input_priority and crafter_input then
          if check_furnace_input() then goto continue end
        end

        -- if not yet found or input priority is off, check if its a valid product
        if insert_to_output and crafter_output then
          if recipe then
            local i = 0
            for _, product in pairs(recipe.products) do
              if product.type == "item" then i = i + 1 end
              if product.name == item_data.item then
                requested_items = requested_items + add_request_to_entity(entity, {
                  entity = entity,
                  slot = i,
                  inventory = defines.inventory.crafter_output,
                  item = item_data.item,
                  count = item_data.count,
                })
                goto continue
              end
            end
          else
            -- check if it has a valid recipe that produces this item
            for category in pairs(entity.prototype.crafting_categories --[[@as table<string,true>]]) do
              if recipes_by_products_by_category[category][item_data.item] then
                local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
                -- make sure a valid recipe exists
                for _, pos_recipe in pairs(recipes_by_products_by_category[category][item_data.item]) do
                  for _, ingredient in pairs(pos_recipe.ingredients) do
                    -- if the ingredients of this possible recipe do not match what is in the machine, it is not valid
                    if ingredient.type == "item" then
                      if not crafter_input or 1 > #crafter_input or (crafter_input[1].valid_for_read and ingredient.name ~= crafter_input[1].name) then
                        goto skip
                      elseif crafter_input and 1 <= #crafter_input and not crafter_input[1].valid_for_read then
                        for _, request in pairs(plan or {}) do
                          for _, inv in pairs(request.items.in_inventory or {}) do
                            ---@cast inv InventoryPosition
                            if inv.inventory == defines.inventory.crafter_input and inv.stack == 0 and request.id.name ~= ingredient.name then
                              -- invalid, this item request collides with whats part of the recipe
                              goto skip
                            end
                          end
                        end
                      end
                    else
                      ---@cast ingredient Ingredient.fluid
                      ---@cast ingredient.fluidbox_index -?
                      if ingredient.fluidbox_index > entity.fluids_count or (entity.get_fluid(ingredient.fluidbox_index) and entity.get_fluid(ingredient.fluidbox_index).name ~= ingredient.name) then
                        goto skip
                      elseif ingredient.fluidbox_index <= entity.fluids_count then
                        -- might be the right fluid in the wrong fluidbox
                        local fluidbox = entity.get_fluid_box_prototype(ingredient.fluidbox_index)
                        if not fluidbox or fluidbox.production_type ~= "input" or fluidbox.filter and fluidbox.filter ~= ingredient.name then
                          goto skip
                        end
                      end
                    end
                  end
                  -- check outputs to verify no output blocks this request
                  local i = 1
                  for _, product in pairs(pos_recipe.products) do
                    if product.type == "item" then
                      if not crafter_output or i > #crafter_output or (crafter_output[i].valid_for_read and product.name ~= crafter_output[i].name) then
                        goto skip
                      elseif crafter_output and i <= #crafter_output and not crafter_output[i].valid_for_read then
                        for _, request in pairs(plan or {}) do
                          for _, inv in pairs(request.items.in_inventory or {}) do
                            ---@cast inv InventoryPosition
                            if inv.inventory == defines.inventory.crafter_output and inv.stack == i - 1 and request.id.name ~= product.name then
                              -- invalid, this item request collides with whats part of the recipe
                              goto skip
                            end
                          end
                        end
                      end
                      i = i + 1
                    else
                      ---@cast product FluidProduct
                      ---@cast product.fluidbox_index -?
                      if product.fluidbox_index > entity.fluids_count or (entity.get_fluid(product.fluidbox_index) and entity.get_fluid(product.fluidbox_index).name ~= product.name) then
                        goto skip
                      elseif product.fluidbox_index <= entity.fluids_count then
                        -- might be the right fluid in the wrong fluidbox
                        local fluidboxes = entity.get_fluid_box_prototype(product.fluidbox_index)
                        for _, fluidbox in pairs(_G.type(fluidboxes) == "userdata" and fluidboxes or { fluidboxes }) do
                          ---@cast fluidbox LuaFluidBoxPrototype
                          if fluidbox.production_type ~= "output" then
                            goto skip
                          end
                        end
                      end
                    end
                  end
                  i = 1
                  local request_amount = item_data.count
                  for _, product in pairs(pos_recipe.products) do
                    if product.type == "item" and product.name == item_data.item then
                      local requested = add_request_to_entity(entity, {
                        entity = entity,
                        slot = i,
                        inventory = defines.inventory.crafter_output,
                        item = item_data.item,
                        count = request_amount,
                      })
                      requested_items = requested_items + requested
                      request_amount = request_amount - requested
                      i = i + 1
                      if request_amount == 0 then
                        goto continue
                      end
                    end
                  end
                  goto continue
                  ::skip::
                end
                break
              end
            end
          end
        end

        -- if product was not found and input priority is off, check if its a valid ingredient
        if crafter_input and not input_priority then
          if check_furnace_input() then goto continue end
        end

      elseif ghost and type == "furnace" then
        -- TODO
      elseif type == "lab" then
        valid_entities = valid_entities + 1
        for i, input in pairs(prototype.lab_inputs or {} --[[@as string[] ]]) do
          if input == item_data.item then
            requested_items = requested_items + add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.lab_input,
              item = item_data.item,
              count = item_data.count,
            })
            goto continue
          end
        end
      end
    elseif insert_target == "general" and not item_data.item then
      if entity.type == "assembling-machine" and entity.get_recipe() then
        valid_entities = valid_entities + 1
        local recipe = entity.get_recipe() ---@cast recipe -?
        local i = 1
        for _, ingredient in pairs(recipe.ingredients) do
          if ingredient.type == "item" then
            requested_items = requested_items + add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.crafter_input,
              item = ingredient.name,
              count = item_data.count * ingredient.amount, --[[@as int]]
            })
            i = i + 1
          end
        end
      end
    elseif insert_target == "fuel" then
      ---@cast item_data.item -?
      local item = prototypes.item[item_data.item]
      local valid
      for _, category in pairs(item.fuel_categories --[[@as string[] ]]) do
        if prototype.burner_prototype.fuel_categories[category] then
          valid = true
          break
        end
      end
      if valid and ghost then
        valid_entities = valid_entities + 1
        local plan = entity.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == defines.inventory.fuel then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        for i = 1, prototype.burner_prototype.fuel_inventory_size do
          local filter = entity.get_inventory_filter(defines.inventory.fuel, i)
          inventory[i] = inventory[i] or filter and filter.name or nil
          if inventory[i] == item_data.item or not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.fuel,
              item = item_data.item,
              count = request_amount,
            })
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
      elseif valid and fuel_inventory and fuel_inventory.name == "fuel" then
        valid_entities = valid_entities + 1
        local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == defines.inventory.fuel then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        for i = 1, #fuel_inventory do
          local stack = fuel_inventory[i] --[[@as LuaItemStack]]
          local filter = fuel_inventory.get_filter(i)
          inventory[i] = inventory[i] or stack.valid_for_read and stack.name or nil
          inventory[i] = inventory[i] or filter and filter.name or nil
          if inventory[i] == item_data.item or not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.fuel,
              item = item_data.item,
              count = request_amount,
            })
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
      end
    elseif insert_target == "modules" then
      ---@cast item_data.item -?
      local item = prototypes.item[item_data.item]
      local inventory_index = type == "beacon" and defines.inventory.beacon_modules or
        type == "mining-drill" and defines.inventory.mining_drill_modules or
        type == "lab" and defines.inventory.lab_modules or
        (type == "assembling-machine" or type == "furnace" or type == "rocket-silo") and defines.inventory.crafter_modules
      local inventory_size = inventory_index and prototype.get_inventory_size(inventory_index, entity.quality)
      if prototype.allowed_module_categories and not prototype.allowed_module_categories[item.category] then goto continue end
      if type == "assembling-machine" or type == "furnace" or type == "rocket-silo" then
        local recipe = entity.get_recipe()
        if recipe then
          if recipe.prototype.allowed_module_categories and not recipe.prototype.allowed_module_categories[item.category] then goto continue end
          for effect in pairs(effects_by_module[item.name]) do
            if not recipe.prototype.allowed_effects[effect] or not prototype.allowed_effects[effect] then goto continue end
          end
        end
      end
      if ghost and inventory_index and inventory_size ~= 0 then
        ---@cast inventory_size -?
        valid_entities = valid_entities + 1
        local plan = entity.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == inventory_index then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        for i = 1, inventory_size do
          if not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = inventory_index,
              item = item_data.item,
              count = request_amount,
            }, 1)
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
      elseif module_inventory and inventory_index and module_inventory.name --[[@as string]]:find "module" then
        valid_entities = valid_entities + 1
        local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == inventory_index then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        for i = 1, inventory_size do
          local stack = module_inventory[i] --[[@as LuaItemStack]]
          inventory[i] = inventory[i] or stack.valid_for_read and stack.name or nil
          if not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = inventory_index,
              item = item_data.item,
              count = request_amount,
            }, 1)
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
      end
    elseif insert_target == "ammo" then
      ---@cast item_data.item -?
      local item = prototypes.item[item_data.item]
      if not ghost and type == "ammo-turret" and ammo_inventory then
        for _, category in pairs(prototype.attack_parameters.ammo_categories --[[@as string[] ]]) do
          if item.ammo_category and item.ammo_category.name == category then
            valid_entities = valid_entities + 1
            local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
            local inventory = {}
            if plan then
              for _, request in pairs(plan) do
                for _, inv in pairs(request.items.in_inventory or {}) do
                  ---@cast inv InventoryPosition
                  if inv.inventory == defines.inventory.turret_ammo then
                    inventory[inv.stack + 1] = request.id.name
                  end
                end
              end
            end
            local request_amount = item_data.count
            for i = 1, #ammo_inventory do
              local stack = ammo_inventory[i] --[[@as LuaItemStack]]
              inventory[i] = inventory[i] or stack.valid_for_read and stack.name or nil
              if inventory[i] == item_data.item or not inventory[i] then
                local requested = add_request_to_entity(entity, {
                  entity = entity,
                  slot = i,
                  inventory = defines.inventory.turret_ammo,
                  item = item_data.item,
                  count = request_amount,
                })
                requested_items = requested_items + requested
                request_amount = request_amount - requested
                if request_amount == 0 then
                  goto continue
                end
              end
            end
            goto continue
          end
        end
      elseif ghost and type == "ammo-turret" then
        for _, category in pairs(prototype.attack_parameters.ammo_categories --[[@as string[] ]]) do
          if item.ammo_category and item.ammo_category.name == category then
            valid_entities = valid_entities + 1
            local plan = entity.insert_plan
            local inventory = {}
            if plan then
              for _, request in pairs(plan) do
                for _, inv in pairs(request.items.in_inventory or {}) do
                  ---@cast inv InventoryPosition
                  if inv.inventory == defines.inventory.turret_ammo then
                    inventory[inv.stack + 1] = request.id.name
                  end
                end
              end
            end
            local request_amount = item_data.count
            for i = 1, prototype.get_inventory_size(defines.inventory.turret_ammo) do
              if inventory[i] == item_data.item or not inventory[i] then
                local requested = add_request_to_entity(entity, {
                  entity = entity,
                  slot = i,
                  inventory = defines.inventory.turret_ammo,
                  item = item_data.item,
                  count = request_amount,
                })
                requested_items = requested_items + requested
                request_amount = request_amount - requested
                if request_amount == 0 then
                  goto continue
                end
              end
            end
            goto continue
          end
        end
      elseif not ghost and (type == "artillery-turret" or type == "artillery-wagon") then
        for _, category in pairs(prototype.attack_parameters.ammo_categories --[[@as string[] ]]) do
          if item.ammo_category and item.ammo_category.name == category then
            valid_entities = valid_entities + 1
            local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
            local inventory = {}
            if plan then
              for _, request in pairs(plan) do
                for _, inv in pairs(request.items.in_inventory or {}) do
                  ---@cast inv InventoryPosition
                  if inv.inventory == defines.inventory.artillery_turret_ammo then
                    inventory[inv.stack + 1] = request.id.name
                  end
                end
              end
            end
            local request_amount = item_data.count
            for i = 1, #ammo_inventory do
              local stack = ammo_inventory[i] --[[@as LuaItemStack]]
              inventory[i] = inventory[i] or stack.valid_for_read and stack.name or nil
              if inventory[i] == item_data.item or not inventory[i] then
                local requested = add_request_to_entity(entity, {
                  entity = entity,
                  slot = i,
                  inventory = defines.inventory.artillery_turret_ammo,
                  item = item_data.item,
                  count = request_amount,
                }, prototype.ammo_stack_limit)
                requested_items = requested_items + requested
                request_amount = request_amount - requested
                if request_amount == 0 then
                  goto continue
                end
              end
            end
            goto continue
          end
        end
      elseif ghost and (type == "artillery-turret" or type == "artillery-wagon") then
        for _, category in pairs(prototype.attack_parameters.ammo_categories --[[@as string[] ]]) do
          if item.ammo_category and item.ammo_category.name == category then
            valid_entities = valid_entities + 1
            local plan = entity.insert_plan
            local inventory = {}
            if plan then
              for _, request in pairs(plan) do
                for _, inv in pairs(request.items.in_inventory or {}) do
                  ---@cast inv InventoryPosition
                  if inv.inventory == defines.inventory.artillery_turret_ammo then
                    inventory[inv.stack + 1] = request.id.name
                  end
                end
              end
            end
            local request_amount = item_data.count
            for i = 1, prototype.get_inventory_size(defines.inventory.artillery_turret_ammo) do
              if inventory[i] == item_data.item or not inventory[i] then
                local requested = add_request_to_entity(entity, {
                  entity = entity,
                  slot = i,
                  inventory = defines.inventory.artillery_turret_ammo,
                  item = item_data.item,
                  count = request_amount,
                }, prototype.ammo_stack_limit)
                requested_items = requested_items + requested
                request_amount = request_amount - requested
                if request_amount == 0 then
                  goto continue
                end
              end
            end
            goto continue
          end
        end
      elseif not ghost and type == "car" and ammo_inventory then
        local request_amount = item_data.count
        for i, gun in pairs(prototype.indexed_guns or {} --[[@as LuaItemPrototype[] ]]) do
          for _, category in pairs(gun.attack_parameters.ammo_categories or {}) do
            if category == item.ammo_category.name then
              valid_entities = valid_entities + 1
              local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
              local inventory = {}
              if plan then
                for _, request in pairs(plan) do
                  for _, inv in pairs(request.items.in_inventory or {}) do
                    ---@cast inv InventoryPosition
                    if inv.inventory == defines.inventory.car_ammo then
                      inventory[inv.stack + 1] = request.id.name
                    end
                  end
                end
              end
              for j = 1, #ammo_inventory do
                local stack = ammo_inventory[i] --[[@as LuaItemStack]]
                inventory[i] = inventory[i] or stack.valid_for_read and stack.name or nil
                if i == j and inventory[i] == item_data.item or not inventory[i] then
                  local requested = add_request_to_entity(entity, {
                    entity = entity,
                    slot = i,
                    inventory = defines.inventory.car_ammo,
                    item = item_data.item,
                    count = request_amount,
                  })
                  requested_items = requested_items + requested
                  request_amount = request_amount - requested
                  if request_amount == 0 then
                    goto continue
                  end
                  break
                end
              end
              break
            end
          end
        end
      elseif ghost and type == "car" then
        local request_amount = item_data.count
        for i, gun in pairs(prototype.indexed_guns or {} --[[@as LuaItemPrototype[] ]]) do
          for _, category in pairs(gun.attack_parameters.ammo_categories or {}) do
            if category == item.ammo_category.name then
              valid_entities = valid_entities + 1
              local plan = entity.insert_plan
              local inventory = {}
              if plan then
                for _, request in pairs(plan) do
                  for _, inv in pairs(request.items.in_inventory or {}) do
                    ---@cast inv InventoryPosition
                    if inv.inventory == defines.inventory.car_ammo then
                      inventory[inv.stack + 1] = request.id.name
                    end
                  end
                end
              end
              for j = 1, prototype.get_inventory_size(defines.inventory.car_ammo, entity.quality) do
                if i == j and inventory[i] == item_data.item or not inventory[i] then
                  local requested = add_request_to_entity(entity, {
                    entity = entity,
                    slot = i,
                    inventory = defines.inventory.car_ammo,
                    item = item_data.item,
                    count = request_amount,
                  })
                  requested_items = requested_items + requested
                  request_amount = request_amount - requested
                  if request_amount == 0 then
                    goto continue
                  end
                  break
                end
              end
              break
            end
          end
        end
      elseif not ghost and type == "spider-vehicle" and ammo_inventory then
        local request_amount = item_data.count
        for i, gun in pairs(prototype.indexed_guns or {} --[[@as LuaItemPrototype[] ]]) do
          for _, category in pairs(gun.attack_parameters.ammo_categories or {}) do
            if category == item.ammo_category.name then
              valid_entities = valid_entities + 1
              local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
              local inventory = {}
              if plan then
                for _, request in pairs(plan) do
                  for _, inv in pairs(request.items.in_inventory or {}) do
                    ---@cast inv InventoryPosition
                    if inv.inventory == defines.inventory.spider_ammo then
                      inventory[inv.stack + 1] = request.id.name
                    end
                  end
                end
              end
              for j = 1, #ammo_inventory do
                local stack = ammo_inventory[i] --[[@as LuaItemStack]]
                inventory[i] = inventory[i] or stack.valid_for_read and stack.name or nil
                if i == j and inventory[i] == item_data.item or not inventory[i] then
                  local requested = add_request_to_entity(entity, {
                    entity = entity,
                    slot = i,
                    inventory = defines.inventory.spider_ammo,
                    item = item_data.item,
                    count = request_amount,
                  })
                  requested_items = requested_items + requested
                  request_amount = request_amount - requested
                  if request_amount == 0 then
                    goto continue
                  end
                  break
                end
              end
              break
            end
          end
        end
      elseif ghost and type == "spider-vehicle" then
        local request_amount = item_data.count
        for i, gun in pairs(prototype.indexed_guns or {} --[[@as LuaItemPrototype[] ]]) do
          for _, category in pairs(gun.attack_parameters.ammo_categories or {}) do
            if category == item.ammo_category.name then
              valid_entities = valid_entities + 1
              local plan = entity.insert_plan
              local inventory = {}
              if plan then
                for _, request in pairs(plan) do
                  for _, inv in pairs(request.items.in_inventory or {}) do
                    ---@cast inv InventoryPosition
                    if inv.inventory == defines.inventory.spider_ammo then
                      inventory[inv.stack + 1] = request.id.name
                    end
                  end
                end
              end
              for j = 1, prototype.get_inventory_size(defines.inventory.spider_ammo, entity.quality) do
                if i == j and inventory[i] == item_data.item or not inventory[i] then
                  local requested = add_request_to_entity(entity, {
                    entity = entity,
                    slot = i,
                    inventory = defines.inventory.spider_ammo,
                    item = item_data.item,
                    count = request_amount,
                  })
                  requested_items = requested_items + requested
                  request_amount = request_amount - requested
                  if request_amount == 0 then
                    goto continue
                  end
                  break
                end
              end
              break
            end
          end
        end
      end
    elseif insert_target == "cargo" then
      ---@cast item_data.item -?
      local item = prototypes.item[item_data.item]
      if not ghost and (type == "car" or type == "spider-vehicle") then
        valid_entities = valid_entities + 1
        local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == defines.inventory.car_trunk then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        for i = 1, #cargo_inventory do
          local stack = cargo_inventory[i] --[[@as LuaItemStack]]
          inventory[i] = inventory[i] or stack.valid_for_read and stack.name or nil
          if inventory[i] == item_data.item or not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.car_trunk,
              item = item_data.item,
              count = request_amount,
            })
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
        goto continue
      elseif ghost and (type == "car" or type == "spider-vehicle") then
        valid_entities = valid_entities + 1
        local plan = entity.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == defines.inventory.car_trunk then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        for i = 1, prototype.get_inventory_size(defines.inventory.car_trunk, entity.quality) do
          if inventory[i] == item_data.item or not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.car_trunk,
              item = item_data.item,
              count = request_amount,
            })
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
        goto continue
      elseif not ghost and type == "container" then
        valid_entities = valid_entities + 1
        local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == defines.inventory.chest then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        for i = 1, #cargo_inventory do
          local stack = cargo_inventory[i] --[[@as LuaItemStack]]
          inventory[i] = inventory[i] or stack.valid_for_read and stack.name or nil
          if inventory[i] == item_data.item or not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.chest,
              item = item_data.item,
              count = request_amount,
            })
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
        goto continue
      elseif ghost and type == "container" then
        valid_entities = valid_entities + 1
        local plan = entity.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == defines.inventory.chest then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        for i = 1, prototype.get_inventory_size(defines.inventory.chest, entity.quality) do
          if inventory[i] == item_data.item or not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.chest,
              item = item_data.item,
              count = request_amount,
            })
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
        goto continue
      elseif not ghost and type == "rocket-silo" then
        valid_entities = valid_entities + 1
        local plan = entity.item_request_proxy and entity.item_request_proxy.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == defines.inventory.rocket_silo_rocket then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        local i = 0
        while true do
          i = i + 1
          local stack = i < #cargo_inventory and cargo_inventory[i] --[[@as LuaItemStack]]
          inventory[i] = inventory[i] or stack and stack.valid_for_read and stack.name or nil
          if inventory[i] == item_data.item or not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.rocket_silo_rocket,
              item = item_data.item,
              count = request_amount,
            })
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
        goto continue
      elseif ghost and type == "rocket-silo" then
        valid_entities = valid_entities + 1
        local plan = entity.insert_plan
        local inventory = {}
        if plan then
          for _, request in pairs(plan) do
            for _, inv in pairs(request.items.in_inventory or {}) do
              ---@cast inv InventoryPosition
              if inv.inventory == defines.inventory.rocket_silo_rocket then
                inventory[inv.stack + 1] = request.id.name
              end
            end
          end
        end
        local request_amount = item_data.count
        local i = 0
        while true do
          i = i + 1
          if inventory[i] == item_data.item or not inventory[i] then
            local requested = add_request_to_entity(entity, {
              entity = entity,
              slot = i,
              inventory = defines.inventory.rocket_silo_rocket,
              item = item_data.item,
              count = request_amount,
            })
            requested_items = requested_items + requested
            request_amount = request_amount - requested
            if request_amount == 0 then
              goto continue
            end
          end
        end
        goto continue
      end
    end
    ::continue::
  end

  if valid_entities == 0 then
    player.create_local_flying_text {
      create_at_cursor = true,
      text = { "notification.no-valid-entities-selected" },
    }
    return
  end

  if requested_items == 0 then
    player.create_local_flying_text {
      create_at_cursor = true,
      text = { "notification.no-items-requested" },
    }
  else
    player.create_local_flying_text {
      create_at_cursor = true,
      text = { "notification.requested-n-items", requested_items },
    }
  end
end)
