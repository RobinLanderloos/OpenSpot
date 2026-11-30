-- Does a group listing have an open spot for what the player wants?
-- Pure: takes plain tables, makes no game calls (see docs/adr/0002, 0003).
local addonName, ns = ...

local Fit = {}
ns.Fit = Fit

Fit.ROLES = { "TANK", "HEALER", "DAMAGER" }

Fit.DEFAULT_TEMPLATE = { TANK = 1, HEALER = 1, DAMAGER = 3 }

-- The role counts a listing may have. A solo player who ticked roles when
-- listing (listing.soloRoles; the server counts them as DPS regardless) will
-- take one of those roles: one counts table per ticked role. Otherwise just
-- the server's counts.
local function countOptions(listing)
  local roles = listing.soloRoles
  if type(roles) ~= "table" or #roles == 0 then return { listing.counts or {} } end
  local options = {}
  for i, role in ipairs(roles) do
    options[i] = { TANK = 0, HEALER = 0, DAMAGER = 0, NOROLE = 0 }
    options[i][role] = 1
  end
  return options
end

-- Open spots per role for one counts table: template minus members with
-- that role.
local function openFor(listing, counts, settings)
  local template = settings and settings.template or Fit.DEFAULT_TEMPLATE
  local free = math.max(0, (listing.maxMembers or 5) - (listing.numMembers or 0))
  local open = { free = free }
  for _, role in ipairs(Fit.ROLES) do
    if listing.kind == "dungeon" then
      local have = counts[role] or 0
      if role == "DAMAGER" then have = have + (counts.NOROLE or 0) end
      -- Never more open spots than free slots (off-template groups).
      open[role] = math.min(free, math.max(0, (template[role] or 0) - have))
    else
      -- No template for raids and other activities: any free slot will do.
      open[role] = free
    end
  end
  return open
end

-- Open spots per role. For a solo player with several ticked roles, the best
-- case per role (they take one of their other roles).
function Fit.OpenSpots(listing, settings)
  local best
  for _, counts in ipairs(countOptions(listing)) do
    local open = openFor(listing, counts, settings)
    if not best then
      best = open
    else
      for _, role in ipairs(Fit.ROLES) do best[role] = math.max(best[role], open[role]) end
    end
  end
  return best
end

-- Is any filtering asked for at all?
function Fit.IsActive(want)
  for _, role in ipairs(Fit.ROLES) do
    if want.mode == "recruit" then
      if (want.needs[role] or 0) > 0 then return true end
    elseif want.mode == "party" then
      if (want.counts[role] or 0) > 0 then return true end
    elseif want.roles[role] then
      return true
    end
  end
  return false
end

-- want = { mode = "solo", roles = { TANK = true, ... } }: any ticked role open.
-- want = { mode = "party", counts = { TANK = n, ... }, size = n }: every count
-- open, and room for the whole party (the player is one of `size`).
-- want = { mode = "recruit", needs = { TANK = n, ... }, free = n }: a listed
-- party looking for players (docs/adr/0006). Every member of the listing must
-- fill a missing spot (members without a role count as DPS), and the listing
-- must fit in our free slots.
local function fitsCounts(listing, counts, want, settings)
  if want.mode == "recruit" then
    if (listing.numMembers or 0) > (want.free or 0) then return false end
    for _, role in ipairs(Fit.ROLES) do
      local have = counts[role] or 0
      if role == "DAMAGER" then have = have + (counts.NOROLE or 0) end
      if have > (want.needs[role] or 0) then return false end
    end
    return true
  end
  local open = openFor(listing, counts, settings)
  if want.mode == "party" then
    if open.free < (want.size or 1) then return false end
    for _, role in ipairs(Fit.ROLES) do
      if open[role] < (want.counts[role] or 0) then return false end
    end
    return true
  end
  for _, role in ipairs(Fit.ROLES) do
    if want.roles[role] and open[role] > 0 then return true end
  end
  return false
end

-- A solo player with ticked roles fits when any one of their roles does.
function Fit.Evaluate(listing, want, settings)
  if not Fit.IsActive(want) then return true end
  if listing.delisted then return false end
  for _, counts in ipairs(countOptions(listing)) do
    if fitsCounts(listing, counts, want, settings) then return true end
  end
  return false
end
