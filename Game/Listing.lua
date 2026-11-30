-- Turns a search result from the client into the plain `listing` table that
-- Fit.Evaluate takes.
local addonName, ns = ...

local Listing = {}
ns.Listing = Listing

local function activityID(info)
  if type(info.activityIDs) == "table" and info.activityIDs[1] then return info.activityIDs[1] end
  return info.activityID
end

-- Every activity a result is listed for, as a list.
function Listing.ActivityIDs(info)
  if type(info.activityIDs) == "table" and #info.activityIDs > 0 then return info.activityIDs end
  return info.activityID and { info.activityID } or {}
end

function Listing.ActivityInfo(info)
  local id = activityID(info)
  if not id or not C_LFGList.GetActivityInfoTable then return nil, id end
  local ok, activity = pcall(C_LFGList.GetActivityInfoTable, id)
  return ok and activity or nil, id
end

-- Returns the listing table, or nil when the result can't be read.
function Listing.FromResult(resultID)
  local info = C_LFGList.GetSearchResultInfo(resultID)
  if not info then return nil end
  local counts = C_LFGList.GetSearchResultMemberCounts and C_LFGList.GetSearchResultMemberCounts(resultID) or {}
  local activity = Listing.ActivityInfo(info)
  local max = activity and tonumber(activity.maxNumPlayers) or 0
  local kind
  if max == 5 then kind = "dungeon"
  elseif max > 5 then kind = "raid"
  else kind = "other"; max = 40 end -- 0 = no limit given
  local numMembers = tonumber(info.numMembers) or 1
  -- A solo player's ticked roles; the server counts them as DPS whatever
  -- they ticked (verified 2026-11-29: assignedRole=DAMAGER next to lfgRoles).
  local soloRoles
  if numMembers == 1 and C_LFGList.GetSearchResultPlayerInfo then
    local ok, p = pcall(C_LFGList.GetSearchResultPlayerInfo, resultID, 1)
    if ok and type(p) == "table" then soloRoles = ns.Rows.MemberRoles(nil, p.lfgRoles, true) end
  end
  return {
    kind = kind,
    numMembers = numMembers,
    maxMembers = max,
    counts = {
      TANK = tonumber(counts.TANK) or 0,
      HEALER = tonumber(counts.HEALER) or 0,
      DAMAGER = tonumber(counts.DAMAGER) or 0,
      NOROLE = tonumber(counts.NOROLE) or 0,
    },
    -- Verified 2026-11-17: one-member listings look exactly like groups (with
    -- *_REMAINING counts), so they are judged like groups (docs/adr/0002).
    delisted = info.isDelisted == true,
    soloRoles = soloRoles,
  }
end
